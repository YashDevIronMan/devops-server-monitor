# DevOps Server Monitor

A Flask-based server monitoring application deployed on Ubuntu 24.04 LTS using Gunicorn, systemd, and Nginx. The project includes automated server setup, resource monitoring, Cron scheduling, security configuration, and Git-based version control.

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
- UFW Firewall
- SSH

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
             Application Endpoints

             Monitoring Script
                   |
          +--------+--------+
          |        |        |
         CPU     Memory    Disk
          |        |        |
          +--------+--------+
                   |
           Application Health
                   |
                   v
           Timestamped Logs

                  Cron
                   |
           Every 5 Minutes
                   |
                   v
           Monitoring Script
```

## 4. Project Structure

```text
devops-server-monitor/
├── app/
│   └── app.py
├── scripts/
│   └── monitor.sh
├── docs/
│   ├── architecture.md
│   ├── merge-conflict.md
│   └── troubleshooting.md
├── setup.sh
├── requirements.txt
├── README.md
├── .gitignore
└── conflict-demo.txt
```

Production files are installed under:

`/opt/devops-server-monitor/`

Runtime logs and the `.env` file are kept outside the Git repository.

## 5. Application Endpoints

| Endpoint | Description |
|---|---|
| `/` | Application welcome page |
| `/health` | Application health status |
| `/info` | Server and application information |
| `/health/details` | Detailed application health information |

Example health response:

```json
{
  "application": "DevOps Monitor",
  "status": "healthy"
}
```

## 6. Deployment Architecture

The application uses:

- Gunicorn as the production application server.
- systemd to manage the application as a background service.
- Nginx as a reverse proxy.
- Environment variables for application configuration.
- A dedicated Linux service account.

The Flask application runs internally on `127.0.0.1:8000`, while Nginx accepts HTTP requests on port 80.

## 7. Automated Installation

The project includes a Bash installation script called `setup.sh`.

The script performs ten main stages:

1. Updates Ubuntu packages.
2. Installs required system packages.
3. Creates the dedicated application user and group.
4. Prepares the production directory.
5. Copies application files and configures environment variables.
6. Creates a Python virtual environment and installs dependencies.
7. Configures the Gunicorn systemd service.
8. Configures Nginx as a reverse proxy.
9. Installs the monitoring script and prepares log directories.
10. Configures Cron automation.

### Error handling and verification

The installer includes:
- Bash error handling.
- Required-file validation.
- Root permission checks.
- Service status verification.
- Nginx configuration validation.
- Application HTTP health checks.
- Cleanup of temporary Cron files.
- Error messages to help identify failed installation stages.

### Installation commands

Clone the repository:

```bash
git clone https://github.com/YashDevIronMan/devops-server-monitor.git
cd devops-server-monitor
```

Run the installer:

```bash
chmod +x setup.sh
sudo ./setup.sh
```

A successful installation displays:

`SETUP COMPLETED SUCCESSFULLY!`

The installer verifies that Gunicorn, Nginx, and Cron are active and that the application health endpoint responds successfully.

## 8. Monitoring and Automation

The monitoring script checks:

| Resource | Warning Threshold |
|---|---:|
| Disk usage | 80% |
| Memory usage | 85% |
| CPU usage | 80% |

Monitoring logs are stored in:

`/opt/devops-server-monitor/logs/monitor.log`

Cron automatically executes the monitoring script every five minutes.

Cron configuration:

```bash
*/5 * * * * /opt/devops-server-monitor/scripts/monitor.sh >> /opt/devops-server-monitor/logs/cron.log 2>&1
```

## 9. Useful Commands

Check application service:

```bash
sudo systemctl status devops-monitor
```

Check Nginx:

```bash
sudo systemctl status nginx
```

Check Cron:

```bash
sudo systemctl status cron
```

Test application health:

```bash
curl -i http://127.0.0.1/health
```

Run monitoring manually:

```bash
sudo -u devopsapp /opt/devops-server-monitor/scripts/monitor.sh
```

View monitoring logs:

```bash
sudo cat /opt/devops-server-monitor/logs/monitor.log
```

View application logs:

```bash
sudo journalctl -u devops-monitor -n 50
```

## 10. Security Configuration

The server deployment includes:

- Dedicated Linux service account.
- Restricted application directory permissions.
- SSH public-key authentication.
- Disabled SSH password authentication.
- UFW firewall configuration.
- Gunicorn bound to localhost.
- Nginx reverse proxy.
- Restricted access to application environment variables.

Firewall rules allow SSH, HTTP, and HTTPS traffic. HTTPS access is permitted by the firewall, but TLS termination is not configured in the current Nginx deployment.

## 11. Failure Testing and Troubleshooting

The application was deliberately stopped to test failure handling.

When Gunicorn was unavailable, Nginx returned:

`HTTP 502 Bad Gateway`

The failure was diagnosed using systemd service status and application logs.

After restarting the application service, the health endpoint returned:

`HTTP 200 OK`

This verified service recovery and application availability.

Additional troubleshooting information is available in:

`docs/troubleshooting.md`

## 12. Git Workflow

The project uses Git and GitHub for version control.

The development workflow includes:

- Meaningful Git commits.
- Separate feature branches.
- Pull requests for merging features.
- Merge conflict demonstration and resolution.
- Project documentation.
- Version tagging with `v1.0`.

Repository:

https://github.com/YashDevIronMan/devops-server-monitor












