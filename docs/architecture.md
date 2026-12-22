# DevOps Server Monitor – System Architecture

## 1. Architecture Diagram

```text
                  USER / WEB BROWSER
                          |
                          | HTTP Request (Port 80)
                          v
                   +-------------+
                   |    NGINX    |
                   | Reverse     |
                   | Proxy       |
                   +-------------+
                          |
                          | Forward Request
                          v
                   +-------------+
                   |  GUNICORN   |
                   | 127.0.0.1  |
                   |   :8000     |
                   +-------------+
                          |
                          v
                   +-------------+
                   | FLASK APP   |
                   | app.py      |
                   +-------------+
                          |
             +------------+-------------+
             |            |             |
             v            v             v
          /health        /info      /health/details


             SERVER MONITORING SYSTEM
                          |
                          v
                   +-------------+
                   | monitor.sh  |
                   +-------------+
                          |
           +--------------+--------------+
           |              |              |
           v              v              v
       CPU Usage     Memory Usage    Disk Usage
                          |
                          v
                 Application Health Check
                          |
                          v
                    Log Files
                          ^
                          |
                    CRON (5 Minutes)


             SYSTEM MANAGEMENT
                          |
              +-----------+-----------+
              |                       |
              v                       v
           systemd                  NGINX
       Manages Gunicorn         Manages HTTP traffic
```

## 2. Component Description

### Nginx
Nginx receives incoming HTTP requests on port 80 and forwards them to Gunicorn.

### Gunicorn
Gunicorn acts as the production WSGI server and runs the Flask application on `127.0.0.1:8000`.

### Flask Application
The Flask application provides:
- `/` – Welcome page.
- `/health` – Application health status.
- `/info` – Server information.
- `/health/details` – Detailed health information.

### systemd
systemd manages the Gunicorn application service and automatically restarts it if it fails.

### Monitoring Script
The Bash monitoring script checks:
- CPU usage.
- Memory usage.
- Disk usage.
- Application availability.

### Cron
Cron automatically executes the monitoring script every five minutes.

### Log Files
The monitoring script stores timestamped monitoring results and warning messages in log files.
