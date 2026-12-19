"""/v1/devices routes (docs/api-contract.md, "Push (FCM)")."""

from flask import g, request

from app.core.auth import require_auth
from app.core.db import session
from app.features.me.services import profile
from app.features.notifications import bp
from app.features.notifications.services import devices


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
