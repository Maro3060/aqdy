"""HTTP routes for /v1/reminders and the internal reminder dispatch."""

from flask import Blueprint, g, jsonify, request

from app.core.auth import require_auth
from app.core.errors import ApiError
from app.features.reminders.services.dispatch import (
    dispatch_due_reminders,
    require_dispatch_secret,
)
from app.features.reminders.services.reminders import (
    create_reminder,
    delete_reminder,
    list_reminders,
    update_reminder,
)

bp = Blueprint("reminders", __name__)


def _json_body():
    if not request.is_json:
        raise ApiError(400, "validation_failed", "Content-Type must be application/json")
    return request.get_json(silent=True)


@bp.get("/v1/reminders")
@require_auth
def get_reminders():
    result = list_reminders(
        g.user_id,
        status=request.args.get("status"),
        raw_limit=request.args.get("limit"),
        cursor=request.args.get("cursor"),
    )
    return jsonify(result), 200


@bp.post("/v1/reminders")
@require_auth
def post_reminder():
    reminder = create_reminder(g.user_id, _json_body())
    return jsonify(reminder), 201


@bp.patch("/v1/reminders/<reminder_id>")
@require_auth
def patch_reminder(reminder_id: str):
    reminder = update_reminder(g.user_id, reminder_id, _json_body())
    return jsonify(reminder), 200


@bp.delete("/v1/reminders/<reminder_id>")
@require_auth
def remove_reminder(reminder_id: str):
    delete_reminder(g.user_id, reminder_id)
    return "", 204


@bp.post("/internal/reminders/dispatch")
def dispatch_reminders():
    """Outside scheduler hook: not an app endpoint, authenticated by the shared secret header."""
    require_dispatch_secret(request.headers.get("X-Dispatch-Secret"))
    return jsonify({"dispatched": dispatch_due_reminders()}), 200
