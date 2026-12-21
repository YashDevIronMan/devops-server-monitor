#!/bin/bash

set -e

# Project configuration
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_DIR="/opt/devops-server-monitor"
APP_USER="devopsapp"
APP_GROUP="devopsapp"

echo "========================================"
echo " DevOps Server Monitor - Automated Setup"
echo "========================================"

# Check root permissions
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Run this script using sudo."
    exit 1
fi

# Check required project files
if [ ! -f "$PROJECT_DIR/app/app.py" ] || [ ! -f "$PROJECT_DIR/requirements.txt" ]; then
    echo "ERROR: Application files are missing."
    exit 1
fi

echo "[1/8] Updating Ubuntu packages..."
apt update

echo "[2/8] Installing required packages..."
apt install -y python3 python3-venv python3-pip nginx curl git

echo "[3/8] Creating application user..."

if ! id "$APP_USER" >/dev/null 2>&1; then
    useradd --system --no-create-home --shell /usr/sbin/nologin "$APP_USER"
fi

echo "[4/8] Preparing production directory..."

mkdir -p "$APP_DIR"
chown "$APP_USER:$APP_GROUP" "$APP_DIR"
chmod 750 "$APP_DIR"

echo "[5/8] Copying application files..."

install -o "$APP_USER" -g "$APP_GROUP" -m 640 \
    "$PROJECT_DIR/app/app.py" "$APP_DIR/app.py"

install -o "$APP_USER" -g "$APP_GROUP" -m 640 \
    "$PROJECT_DIR/requirements.txt" "$APP_DIR/requirements.txt"

# Create environment file only if it does not exist
if [ ! -f "$APP_DIR/.env" ]; then
    cat > "$APP_DIR/.env" <<'EOF'
APP_HOST=127.0.0.1
APP_PORT=8000
APP_DEBUG=False
EOF
fi

chown "$APP_USER:$APP_GROUP" "$APP_DIR/.env"
chmod 600 "$APP_DIR/.env"

echo "[6/8] Installing Python dependencies..."

if [ ! -d "$APP_DIR/venv" ]; then
    runuser -u "$APP_USER" -- python3 -m venv "$APP_DIR/venv"
fi

runuser -u "$APP_USER" -- "$APP_DIR/venv/bin/pip" install \
    -r "$APP_DIR/requirements.txt"

echo "[7/8] Configuring systemd service..."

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
ExecStart=$APP_DIR/venv/bin/gunicorn --workers 2 --bind \${APP_HOST}:\${APP_PORT} app:app
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

echo "[8/8] Configuring Nginx..."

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

systemctl daemon-reload
systemctl enable devops-monitor
systemctl restart devops-monitor

nginx -t
systemctl reload nginx

echo "========================================"
echo " Setup completed successfully!"
echo "========================================"

echo "Checking application health..."

if curl --fail --silent http://127.0.0.1/health; then
    echo
    echo "Application is healthy!"
else
    echo
    echo "WARNING: Application health check failed."
    exit 1
fi
