"""Small Flask application deployed by the Session 10 CI/CD pipeline."""

import os

from flask import Flask, jsonify


def create_app():
    """Create the Flask application so tests can use an isolated instance."""
    app = Flask(__name__)

    @app.get("/")
    def index():
        return jsonify(
            message="Hello from Session 10! This application was deployed to EC2 using SSM.",
            version=os.getenv("APP_VERSION", "development"),
        )

    @app.get("/health")
    def health():
        return jsonify(status="healthy")

    return app


app = create_app()


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.getenv("PORT", "8000")))
