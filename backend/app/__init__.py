"""Aqdy Flask app factory."""

from flask import Flask

from app.core.config import Settings
from app.core.errors import register_error_handlers
from app.core.health import health_bp


def create_app(settings: Settings | None = None) -> Flask:
    settings = settings or Settings.from_env()
    app = Flask(__name__)
    app.config["SETTINGS"] = settings
    app.config["TESTING"] = settings.testing
    register_error_handlers(app)
    app.register_blueprint(health_bp)
    return app
