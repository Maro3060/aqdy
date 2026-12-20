"""The notifications feature: notifications feed, device tokens and FCM pushes."""

from flask import Blueprint

bp = Blueprint("notifications", __name__)

from app.features.notifications import routes  # noqa: E402,F401  (registers the routes on bp)
