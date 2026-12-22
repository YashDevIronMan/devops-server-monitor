```bash
#!/bin/bash

# Stop execution if any command fails
set -e

# ==========================================
# PROJECT CONFIGURATION
# ==========================================

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="/opt/devops-server-monitor"
APP_USER="devopsapp"
APP_GROUP="devopsapp"

echo "=========================================="
echo " DevOps Server Monitor - Automated Setup"
echo "=========================================="

# ==========================================
# ROOT PERMISSION CHECK
# ==========================================

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run using sudo."
    exit 1
fi

# ==========================================
# CHECK REQUIRED PROJECT FILES
# ==========================================

if [ ! -f "$PROJECT_DIR/app/app.py" ] ||
   [ ! -f "$PROJECT_DIR/requirements.txt" ] ||
   [ ! -f "$PROJECT_DIR/scripts/monitor.sh" ]; then

    echo "ERROR: Required project files are missing."
    exit 1
fi

# ==========================================
# 1. UPDATE UBUNTU PACKAGES
# ==========================================

echo "[1/10] Updating Ubuntu packages..."

apt update

# ==========================================
# 2. INSTALL REQUIRED PACKAGES
# ==========================================

echo "[2/10] Installing required packages..."

apt install -y \
    python3 \
    python3-venv \
    python3-pip \
    nginx \
    curl \
    git \
    cron

# ==========================================
# 3. CREATE APPLICATION USER
# ==========================================

echo "[3/10] Creating application user..."

if ! id "$APP_USER" >/dev/null 2>&1; then

    useradd --system --user-group --no-create-home \
        --shell /usr/sbin/nologin "$APP_USER"

fi

# ==========================================
# 4. PREPARE PRODUCTION DIRECTORY
# ==========================================

echo "[4/10] Preparing production directory..."

mkdir -p "$APP_DIR"

chown "$APP_USER:$APP_GROUP" "$APP_DIR"

chmod 750 "$APP_DIR"

# ==========================================
# 5. COPY APPLICATION FILES
# ==========================================

echo "[5/10] Copying application files..."

install -o "$APP_USER" -g "$APP_GROUP" -m 640 \
    "$PROJECT_DIR/app/app.py" "$APP_DIR/app.py"

install -o "$APP_USER" -g "$APP_GROUP" -m 640 \
    "$PROJECT_DIR/requirements.txt" "$APP_DIR/requirements.txt"

# Create environment file only if missing

if [ ! -f "$APP_DIR/.env" ]; then

    cat > "$APP_DIR/.env" <<'EOF'
APP_HOST=127.0.0.1
APP_PORT=8000
APP_DEBUG=False
EOF

fi

chown "$APP_USER:$APP_GROUP" "$APP_DIR/.env"

chmod 600 "$APP_DIR/.env"

# ==========================================
# 6. INSTALL PYTHON DEPENDENCIES
# ==========================================

echo "[6/10] Installing Python dependencies..."

if [ ! -d "$APP_DIR/venv" ]; then

    runuser -u "$APP_USER" -- \
        python3 -m venv "$APP_DIR/venv"

fi

runuser -u "$APP_USER" -- \
    "$APP_DIR/venv/bin/pip" install \
    -r "$APP_DIR/requirements.txt"

# ==========================================
# 7. CONFIGURE SYSTEMD SERVICE
# ==========================================

echo "[7/10] Configuring systemd service..."

cat > /etc/systemd/system/devops-monitor.service <<EOF
[Unit]
Description=DevOps Server Monitor Flask Application
After=network.target

[Service]
User=$APP_USER
Group=$APP_GROUP
WorkingDirectory=$APP_DIR
EnvironmentFile=$APP_DIR/.env
Environment="HOME=$APP_DIR"
ExecStart=$APP_DIR/venv/bin/gunicorn --workers 2 --bind 127.0.0.1:8000 app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload

systemctl enable devops-monitor

systemctl restart devops-monitor

# ==========================================
# 8. CONFIGURE NGINX
# ==========================================

echo "[8/10] Configuring Nginx..."

cat > /etc/nginx/sites-available/devops-monitor <<'EOF'
server {
    listen 80;
    server_name _;

    location / {
        proxy_pass http://127.0.0.1:8000;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

ln -sfn /etc/nginx/sites-available/devops-monitor \
    /etc/nginx/sites-enabled/devops-monitor

rm -f /etc/nginx/sites-enabled/default

nginx -t

systemctl enable --now nginx

systemctl reload nginx

# ==========================================
# 9. CONFIGURE MONITORING
# ==========================================

echo "[9/10] Configuring monitoring..."

mkdir -p "$APP_DIR/scripts"

mkdir -p "$APP_DIR/logs"

install -o "$APP_USER" -g "$APP_GROUP" -m 750 \
    "$PROJECT_DIR/scripts/monitor.sh" \
    "$APP_DIR/scripts/monitor.sh"

chown "$APP_USER:$APP_GROUP" "$APP_DIR/logs"

chmod 750 "$APP_DIR/logs"

# ==========================================
# 10. CONFIGURE CRON AUTOMATION
# ==========================================

echo "[10/10] Configuring Cron automation..."

systemctl enable --now cron

CRON_JOB="*/5 * * * * $APP_DIR/scripts/monitor.sh >> $APP_DIR/logs/cron.log 2>&1"

TEMP_CRON=$(mktemp)

crontab -u "$APP_USER" -l 2>/dev/null > "$TEMP_CRON" || true

if ! grep -Fq "$CRON_JOB" "$TEMP_CRON"; then

    echo "$CRON_JOB" >> "$TEMP_CRON"

    crontab -u "$APP_USER" "$TEMP_CRON"

fi

rm -f "$TEMP_CRON"

# ==========================================
# APPLICATION HEALTH CHECK
# ==========================================

echo "Checking application health..."

HEALTH_STATUS=0

for attempt in {1..10}; do

    if curl --fail --silent --max-time 5 \
        http://127.0.0.1/health; then

        HEALTH_STATUS=1
        break

    fi

    echo "Waiting for application... ($attempt/10)"

    sleep 2

done

if [ "$HEALTH_STATUS" -ne 1 ]; then

    echo "ERROR: Application health check failed."

    systemctl status devops-monitor --no-pager || true

    exit 1

fi

echo
echo "=========================================="
echo " SETUP COMPLETED SUCCESSFULLY!"
echo "=========================================="

echo "Application: DevOps Server Monitor"
echo "Web Server: Nginx"
echo "Application Server: Gunicorn"
echo "Service Manager: systemd"
echo "Monitoring: Enabled"
echo "Cron Schedule: Every 5 minutes"
echo
echo "Application health check: PASSED"
echo "=========================================="
```
