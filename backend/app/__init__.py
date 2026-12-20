"""Aqdy Flask app factory."""

from flask import Flask

from app.core.config import Settings
from app.core.db import init_db
from app.core.errors import register_error_handlers
from app.core.health import health_bp
from app.features import register_features
from app.features.reminders.services.dispatch import start_dispatch_loop


def create_app(settings: Settings | None = None) -> Flask:
    settings = settings or Settings.from_env()
    app = Flask(__name__)
    app.config["SETTINGS"] = settings
    app.config["TESTING"] = settings.testing
    register_error_handlers(app)
    init_db(app)
    app.register_blueprint(health_bp)
    register_features(app)
    if not app.config.get("TESTING"):
        start_dispatch_loop(app)
    return app
