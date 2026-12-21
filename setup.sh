#!/bin/bash

# Exit if any command fails
set -e

echo "===================================="
echo " DevOps Server Monitor Setup"
echo "===================================="

# Check whether script is running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run this script using sudo."
    exit 1
fi

# Update Ubuntu package list
echo "[1/5] Updating package lists..."
apt update

# Install required packages
echo "[2/5] Installing required packages..."
apt install -y python3 python3-venv python3-pip nginx curl git

# Create application user
echo "[3/5] Creating application user..."

if ! id devopsapp >/dev/null 2>&1; then
    useradd --system --no-create-home --shell /usr/sbin/nologin devopsapp
fi

echo "[4/5] Preparing application directory..."

mkdir -p /opt/devops-server-monitor

echo "[5/5] Setup prerequisites completed!"

echo "Next: Configure the application, Gunicorn, systemd and Nginx."
