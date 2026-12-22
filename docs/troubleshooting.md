# Troubleshooting and Failure Recovery

## 1. Objective

This document explains how failures in the DevOps Server Monitor application were identified, diagnosed and resolved.

## 2. Failure Scenario: Application Service Stopped

The Gunicorn application service was deliberately stopped to test the failure-handling mechanism.

Command:

```bash
sudo systemctl stop devops-monitor
```

## 3. Observed Error

The application was accessed through Nginx using:

```bash
curl -i http://127.0.0.1/health
```

The response was:

```text
HTTP/1.1 502 Bad Gateway
```

This indicated that Nginx could not communicate with the Gunicorn application server.

## 4. Diagnosis

The application service status was checked using:

```bash
sudo systemctl status devops-monitor
```

The service was found inactive.

The systemd journal can also be inspected using:

```bash
sudo journalctl -u devops-monitor -n 50 --no-pager
```

## 5. Recovery

The application service was restarted:

```bash
sudo systemctl start devops-monitor
```

Its status was verified:

```bash
sudo systemctl is-active devops-monitor
```

Expected output:

```text
active
```

## 6. Health Verification

The application was tested again:

```bash
curl -i http://127.0.0.1/health
```

Successful response:

```text
HTTP/1.1 200 OK
```

Example JSON response:

```json
{
  "application": "DevOps Monitor",
  "status": "healthy"
}
```

## 7. Additional Gunicorn Configuration Issue

During automated deployment testing, Gunicorn initially failed because the systemd service received an empty bind address.

The incorrect configuration was:

```text
--bind :
```

It was corrected to:

```text
--bind 127.0.0.1:8000
```

After reloading systemd and restarting the service, Gunicorn started successfully.

## 8. Conclusion

The failure-testing exercise demonstrated how to:

- Identify an application failure.
- Inspect systemd service status.
- Diagnose a reverse-proxy error.
- Restore the application service.
- Verify recovery through HTTP health checks.

The monitoring script also records application health failures in timestamped logs.
