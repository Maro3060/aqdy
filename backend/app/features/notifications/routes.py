"""/v1/devices and /v1/notifications routes (docs/api-contract.md, "Notifications")."""

from flask import g, jsonify, request

from app.core.auth import require_auth
from app.core.db import session
from app.features.me.services import profile
from app.features.notifications import bp
from app.features.notifications.services import devices, feed


@bp.get("/v1/notifications")
@require_auth
def list_notifications():
    limit = feed.parse_limit(request.args.get("limit"))
    cursor_raw = request.args.get("cursor")
    cursor = feed.decode_cursor(cursor_raw) if cursor_raw is not None else None
    return jsonify(
        feed.list_notifications(g.user_id, limit=limit, cursor=cursor)
    )


@bp.post("/v1/notifications/<uuid:notification_id>/read")
@require_auth
def read_notification(notification_id):
    feed.mark_read(g.user_id, notification_id)
    session.commit()
    return "", 204


@bp.post("/v1/notifications/read-all")
@require_auth
def read_all_notifications():
    feed.mark_all_read(g.user_id)
    session.commit()
    return "", 204


@bp.post("/v1/devices")
@require_auth
def post_device():
    token, platform = devices.validate_device(request.get_json(silent=True))
    profile.get_or_create_user(g.user_id, g.token_email)
    devices.register_device(g.user_id, token, platform)
    session.commit()
    return "", 204


@bp.delete("/v1/devices/<path:token>")
@require_auth
def delete_device(token: str):
    devices.remove_device(g.user_id, token)
    session.commit()
    return "", 204
