"""The history feature: the user's chats (GET /v1/chats, DELETE /v1/chats/{chat_id})."""

from flask import Blueprint

bp = Blueprint("history", __name__)

from app.features.history import routes  # noqa: E402,F401  (registers the routes on bp)
