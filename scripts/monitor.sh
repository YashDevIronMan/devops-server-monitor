#!/bin/bash

# Monitoring thresholds
DISK_THRESHOLD=80
MEMORY_THRESHOLD=85
CPU_THRESHOLD=80

# Log configuration
PROJECT_DIR="$(dirname "$(dirname "$(realpath "$0")")")"
LOG_DIR="$PROJECT_DIR/logs"
LOG_FILE="$LOG_DIR/monitor.log"

mkdir -p "$LOG_DIR"

# Timestamped logging function
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_message "========== Monitoring Started =========="

# 1. Disk usage
DISK_USAGE=$(df / | awk 'NR==2 {gsub("%","",$5); print $5}')

log_message "Disk Usage: ${DISK_USAGE}%"

if [ "$DISK_USAGE" -ge "$DISK_THRESHOLD" ]; then
    log_message "WARNING: Disk usage is above threshold!"
fi

# 2. Memory usage
MEMORY_USAGE=$(free | awk '/Mem:/ {printf "%.0f", ($3/$2)*100}')

log_message "Memory Usage: ${MEMORY_USAGE}%"

if [ "$MEMORY_USAGE" -ge "$MEMORY_THRESHOLD" ]; then
    log_message "WARNING: Memory usage is above threshold!"
fi

# 3. CPU usage
read -r cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

PREV_IDLE=$((idle + iowait))
PREV_TOTAL=$((user + nice + system + idle + iowait + irq + softirq + steal))

sleep 1

read -r cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat

IDLE=$((idle + iowait))
TOTAL=$((user + nice + system + idle + iowait + irq + softirq + steal))

CPU_TOTAL=$((TOTAL - PREV_TOTAL))

if [ "$CPU_TOTAL" -gt 0 ]; then
    CPU_USAGE=$(( (100 * (CPU_TOTAL - (IDLE - PREV_IDLE))) / CPU_TOTAL ))
else
    CPU_USAGE=0
fi

log_message "CPU Usage: ${CPU_USAGE}%"

if [ "$CPU_USAGE" -ge "$CPU_THRESHOLD" ]; then
    log_message "WARNING: CPU usage is above threshold!"
fi

# 4. Application health check
if curl --fail --silent --max-time 5 http://127.0.0.1/health > /dev/null; then
    log_message "Application Status: HEALTHY"
else
    log_message "WARNING: Application health check FAILED!"
fi

log_message "========== Monitoring Completed =========="
