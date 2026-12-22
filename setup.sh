#!/usr/bin/env bash
# DevOps Server Monitor - repeatable Ubuntu 24.04 deployment
# Installs Flask/Gunicorn behind Nginx, configures systemd, monitoring and cron.

set -Eeuo pipefail

readonly SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly APP_DIR="/opt/devops-server-monitor"
readonly APP_USER="devopsapp"
readonly APP_GROUP="devopsapp"
readonly SERVICE_NAME="devops-monitor"
readonly SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"
readonly NGINX_SITE="/etc/nginx/sites-available/devops-monitor"
readonly NGINX_LINK="/etc/nginx/sites-enabled/devops-monitor"
readonly HEALTH_URL="http://127.0.0.1/health"
readonly LOG_DIR="/var/log/devops-server-monitor-setup"

TEMP_CRON=""
CURRENT_STEP="initialization"

log() { printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }

cleanup() {
    if [[ -n "$TEMP_CRON" && -f "$TEMP_CRON" ]]; then
        rm -f -- "$TEMP_CRON"
    fi
}

on_error() {
    local rc=$?
    local line="${BASH_LINENO[0]:-unknown}"
    printf '\nERROR: Setup failed during: %s (line %s, exit code %s).\n' "$CURRENT_STEP" "$line" "$rc" >&2
    printf 'Check system logs with: journalctl -u %s -n 50 --no-pager\n' "$SERVICE_NAME" >&2
    exit "$rc"
}

trap cleanup EXIT
trap on_error ERR

fail() { log "ERROR: $*" >&2; exit 1; }

require_root() {
    [[ "$EUID" -eq 0 ]] || fail "Run this script with sudo: sudo ./setup.sh"
}

check_platform() {
    [[ -r /etc/os-release ]] || fail "Cannot identify operating system."
    # shellcheck disable=SC1091
    . /etc/os-release
    [[ "${ID:-}" == "ubuntu" ]] || fail "This script supports Ubuntu; detected ${PRETTY_NAME:-unknown}."
    command -v apt-get >/dev/null 2>&1 || fail "apt-get is not available."
    command -v systemctl >/dev/null 2>&1 || fail "systemctl is not available. Enable systemd in WSL or use Ubuntu with systemd."
    [[ "$(ps -p 1 -o comm= | tr -d '[:space:]')" == "systemd" ]] || fail "systemd is not PID 1. Enable systemd before running this deployment."
}

check_project_files() {
    local required
    for required in \
        "$SCRIPT_DIR/app/app.py" \
        "$SCRIPT_DIR/requirements.txt" \
        "$SCRIPT_DIR/scripts/monitor.sh"; do
        [[ -f "$required" ]] || fail "Required project file is missing: $required"
    done
    [[ -s "$SCRIPT_DIR/requirements.txt" ]] || fail "requirements.txt is empty."
    bash -n "$SCRIPT_DIR/scripts/monitor.sh" || fail "scripts/monitor.sh contains a Bash syntax error."
}

wait_for_service() {
    local unit="$1" attempt
    for attempt in {1..15}; do
        if systemctl is-active --quiet "$unit"; then
            return 0
        fi
        sleep 2
    done
    systemctl status "$unit" --no-pager -l || true
    journalctl -u "$unit" -n 40 --no-pager || true
    return 1
}

main() {
    require_root
    check_platform
    check_project_files

    printf '\n==============================================\n'
    printf ' DevOps Server Monitor - Automated Setup\n'
    printf '==============================================\n'

    CURRENT_STEP="1/10 - updating Ubuntu package lists"
    log "[1/10] Updating Ubuntu package lists..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update

    CURRENT_STEP="2/10 - installing system packages"
    log "[2/10] Installing required packages..."
    apt-get install -y --no-install-recommends \
        python3 python3-venv python3-pip nginx curl git cron util-linux ca-certificates

    CURRENT_STEP="3/10 - creating/verifying application user and group"
    log "[3/10] Creating/verifying application user..."
    if ! getent group "$APP_GROUP" >/dev/null; then
        groupadd --system "$APP_GROUP"
    fi
    if ! id "$APP_USER" >/dev/null 2>&1; then
        useradd --system --gid "$APP_GROUP" --no-create-home \
            --home-dir "$APP_DIR" --shell /usr/sbin/nologin "$APP_USER"
    else
        usermod --gid "$APP_GROUP" --shell /usr/sbin/nologin "$APP_USER"
    fi

    CURRENT_STEP="4/10 - preparing application directory"
    log "[4/10] Preparing production directory..."
    install -d -o "$APP_USER" -g "$APP_GROUP" -m 0750 "$APP_DIR"

    CURRENT_STEP="5/10 - installing application and environment configuration"
    log "[5/10] Installing application files..."
    install -o "$APP_USER" -g "$APP_GROUP" -m 0640 \
        "$SCRIPT_DIR/app/app.py" "$APP_DIR/app.py"
    install -o "$APP_USER" -g "$APP_GROUP" -m 0640 \
        "$SCRIPT_DIR/requirements.txt" "$APP_DIR/requirements.txt"

    if [[ ! -f "$APP_DIR/.env" ]]; then
        install -o "$APP_USER" -g "$APP_GROUP" -m 0600 /dev/null "$APP_DIR/.env"
        cat > "$APP_DIR/.env" <<'ENVEOF'
APP_HOST=127.0.0.1
APP_PORT=8000
APP_DEBUG=False
ENVEOF
    fi
    chown "$APP_USER:$APP_GROUP" "$APP_DIR/.env"
    chmod 0600 "$APP_DIR/.env"

    CURRENT_STEP="6/10 - creating virtual environment and installing Python requirements"
    log "[6/10] Installing Python dependencies..."
    if [[ ! -x "$APP_DIR/venv/bin/python" ]]; then
        runuser -u "$APP_USER" -- python3 -m venv "$APP_DIR/venv"
    fi
    chown -R "$APP_USER:$APP_GROUP" "$APP_DIR/venv"
    runuser -u "$APP_USER" -- "$APP_DIR/venv/bin/python" -m pip install --upgrade pip
    runuser -u "$APP_USER" -- "$APP_DIR/venv/bin/python" -m pip install -r "$APP_DIR/requirements.txt"
    [[ -x "$APP_DIR/venv/bin/gunicorn" ]] || fail "Gunicorn executable was not installed. Check requirements.txt."

    CURRENT_STEP="7/10 - writing and starting systemd/Gunicorn service"
    log "[7/10] Configuring systemd service..."
    cat > "$SERVICE_FILE" <<SERVICEEOF
[Unit]
Description=DevOps Server Monitor Flask Application
Wants=network-online.target
After=network-online.target

[Service]
Type=simple
User=$APP_USER
Group=$APP_GROUP
WorkingDirectory=$APP_DIR
EnvironmentFile=$APP_DIR/.env
Environment=HOME=$APP_DIR
ExecStart=$APP_DIR/venv/bin/gunicorn --workers 2 --bind 127.0.0.1:8000 app:app
Restart=on-failure
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
SERVICEEOF
    chmod 0644 "$SERVICE_FILE"
    systemctl daemon-reload
    systemctl enable "$SERVICE_NAME"
    systemctl restart "$SERVICE_NAME"
    wait_for_service "$SERVICE_NAME" || fail "Gunicorn service did not become active."
    log "[OK] Gunicorn service is active."

    CURRENT_STEP="8/10 - configuring and starting Nginx reverse proxy"
    log "[8/10] Configuring Nginx..."
    cat > "$NGINX_SITE" <<'NGINXEOF'
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
NGINXEOF
    ln -sfn "$NGINX_SITE" "$NGINX_LINK"
    rm -f /etc/nginx/sites-enabled/default
    nginx -t
    systemctl enable --now nginx
    systemctl reload nginx
    wait_for_service nginx || fail "Nginx did not become active."
    log "[OK] Nginx is active."

    CURRENT_STEP="9/10 - installing monitoring script and log directory"
    log "[9/10] Configuring monitoring..."
    install -d -o "$APP_USER" -g "$APP_GROUP" -m 0750 "$APP_DIR/scripts" "$APP_DIR/logs"
    install -o "$APP_USER" -g "$APP_GROUP" -m 0750 \
        "$SCRIPT_DIR/scripts/monitor.sh" "$APP_DIR/scripts/monitor.sh"

    CURRENT_STEP="10/10 - enabling Cron and installing monitoring schedule"
    log "[10/10] Configuring Cron automation..."
    systemctl enable --now cron
    wait_for_service cron || fail "Cron service did not become active."
    TEMP_CRON="$(mktemp)"
    crontab -u "$APP_USER" -l 2>/dev/null > "$TEMP_CRON" || true
    local cron_job="*/5 * * * * $APP_DIR/scripts/monitor.sh >> $APP_DIR/logs/cron.log 2>&1"
    if ! grep -Fqx -- "$cron_job" "$TEMP_CRON"; then
        printf '%s\n' "$cron_job" >> "$TEMP_CRON"
        crontab -u "$APP_USER" "$TEMP_CRON"
    fi
    rm -f -- "$TEMP_CRON"
    TEMP_CRON=""

    CURRENT_STEP="final service and HTTP health verification"
    log "Verifying services..."
    wait_for_service "$SERVICE_NAME" || fail "Gunicorn is not active during final verification."
    wait_for_service nginx || fail "Nginx is not active during final verification."
    wait_for_service cron || fail "Cron is not active during final verification."

    log "Checking HTTP health endpoint..."
    local healthy=0 attempt
    for attempt in {1..10}; do
        if curl --fail --silent --show-error --max-time 5 "$HEALTH_URL"; then
            healthy=1
            printf '\n'
            break
        fi
        log "Health check attempt $attempt/10 failed; retrying in 2 seconds..."
        sleep 2
    done
    [[ "$healthy" -eq 1 ]] || {
        systemctl status "$SERVICE_NAME" nginx --no-pager -l || true
        journalctl -u "$SERVICE_NAME" -n 40 --no-pager || true
        fail "HTTP health check failed at $HEALTH_URL"
    }

    log "Verifying installed Cron entry..."
    crontab -u "$APP_USER" -l | grep -Fqx -- "$cron_job" || fail "Expected monitoring Cron entry was not found."

    printf '\n==============================================\n'
    printf ' SETUP COMPLETED SUCCESSFULLY!\n'
    printf '==============================================\n'
    printf 'Application: DevOps Server Monitor\n'
    printf 'Web server: Nginx (port 80)\n'
    printf 'Application server: Gunicorn (127.0.0.1:8000)\n'
    printf 'Service manager: systemd\n'
    printf 'Monitoring: installed\n'
    printf 'Cron schedule: every 5 minutes\n'
    printf 'Health check: PASSED (HTTP endpoint)\n'
    printf '==============================================\n'
}

main "$@"
