"""Aqdy Flask app factory."""

from flask import Flask

from app.core.config import Settings
from app.core.db import init_db
from app.core.errors import register_error_handlers
from app.core.health import health_bp
from app.features import register_features


def create_app(settings: Settings | None = None) -> Flask:
    settings = settings or Settings.from_env()
    app = Flask(__name__)
    app.config["SETTINGS"] = settings
    app.config["TESTING"] = settings.testing
    register_error_handlers(app)
    init_db(app)
    app.register_blueprint(health_bp)
    register_features(app)
    return app
