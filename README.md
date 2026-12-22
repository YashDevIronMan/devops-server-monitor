# DevOps Server Monitor

A Flask-based server monitoring application deployed on Ubuntu Linux using Gunicorn, systemd, and Nginx.

## 1. Project Overview

The DevOps Server Monitor monitors important server resources and checks application availability.

It monitors:
- CPU usage
- Memory usage
- Disk usage
- Application health

The monitoring script records timestamped logs and generates warnings when resource usage exceeds configured thresholds.

## 2. Technologies Used

- Ubuntu 24.04 LTS
- Python 3
- Flask
- Gunicorn
- Nginx
- systemd
- Bash scripting
- Cron
- Git and GitHub

## 3. Project Architecture

```text
User / Browser
      |
      v
   Nginx
  Port 80
      |
      v
  Gunicorn
127.0.0.1:8000
      |
      v
 Flask Application
      |
      v
  /health Endpoint

Monitoring Script
      |
      +---- CPU Usage
      +---- Memory Usage
      +---- Disk Usage
      +---- Application Health
      |
      v
 Timestamped Log Files

Cron
Runs monitoring every 5 minutes

4. Project Structure
devops-project/
├── app/
│   └── app.py
├── scripts/
│   └── monitor.sh
├── logs/
├── setup.sh
├── requirements.txt
├── README.md
└── .gitignore

5. Application Endpoints
Endpoint	Description
/	Displays application welcome message
/health	Returns application health status
Example health response:
{
  "application": "DevOps Monitor",
  "status": "healthy"
}

6. Deployment
The application uses:
- Gunicorn as the production application server.
- systemd to manage the application as a background service.
- Nginx as a reverse proxy.
- Environment variables for application configuration.
The application runs internally on 127.0.0.1:8000, while Nginx accepts HTTP requests on port 80.
7. Monitoring and Automation
The monitoring script checks:
Resource	Warning Threshold
Disk usage	80%
Memory usage	85%
CPU usage	80%
Monitoring logs are stored in:
/opt/devops-server-monitor/logs/monitor.log

Cron automatically executes the monitoring script every five minutes.
8. Installation
Clone the repository:
git clone https://github.com/YashDevIronMan/devops-server-monitor.git
cd devops-server-monitor

Run the automated setup:
chmod +x setup.sh
sudo ./setup.sh

The setup script installs dependencies, prepares the application environment, configures Gunicorn, systemd, Nginx, monitoring and Cron.
9. Useful Commands
Check application service:
sudo systemctl status devops-monitor

Check Nginx:
sudo systemctl status nginx

Test application health:
curl http://127.0.0.1/health

Run monitoring manually:
./scripts/monitor.sh

View monitoring logs:
cat /opt/devops-server-monitor/logs/monitor.log

10. Security
The project includes:
- Dedicated Linux service account.
- Restricted application directory permissions.
- SSH public-key authentication.
- Disabled SSH password authentication.
- UFW firewall configuration.
- Gunicorn bound to localhost.
- Nginx reverse proxy.
11. Failure Testing
The application was deliberately stopped to test failure handling.

Nginx returned HTTP 502 Bad Gateway when Gunicorn was unavailable.

After restarting the application service, the health endpoint returned HTTP 200 OK.

This verified service recovery and monitoring functionality.











