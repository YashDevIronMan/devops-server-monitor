import os
from flask import Flask, jsonify

app = Flask(__name__)


@app.route("/")
def home():
    return "Welcome to DevOps Monitor!"


@app.route("/health", methods=["GET"])
def health():
    return jsonify({
        "status": "healthy",
        "application": "DevOps Monitor"
    })

@app.route("/info", methods=["GET"])
def server_info():
    import platform

    return jsonify({
        "application": "DevOps Monitor",
        "operating_system": platform.system(),
        "python_version": platform.python_version(),
        "hostname": platform.node()
    })

@app.route("/health/details", methods=["GET"])
def detailed_health():
    import datetime

    return jsonify({
        "status": "healthy",
        "application": "DevOps Monitor",
        "timestamp": datetime.datetime.now().isoformat()
    })


if __name__ == "__main__":
    host = os.getenv("APP_HOST", "127.0.0.1")
    port = int(os.getenv("APP_PORT", "5000"))
    debug = os.getenv("APP_DEBUG", "False").lower() == "true"

    app.run(host=host, port=port, debug=debug)
