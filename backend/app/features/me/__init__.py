"""The me feature: profile (/v1/me), plan switch and plan limits."""

from flask import Blueprint

bp = Blueprint("me", __name__, url_prefix="/v1/me")

from app.features.me import routes  # noqa: E402,F401  (registers the routes on bp)
