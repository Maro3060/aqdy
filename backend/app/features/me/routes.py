"""/v1/me routes (docs/api-contract.md, "Profile" and "Plans")."""

from flask import g, request

from app.core.auth import require_auth
from app.core.db import session
from app.features.me import bp
from app.features.me.services import profile


@bp.get("")
@require_auth
def get_me():
    user = profile.get_or_create_user(g.user_id, g.token_email)
    session.commit()
    return profile.profile_dict(user)


@bp.put("")
@require_auth
def put_me():
    fields = profile.validate_profile_update(request.get_json(silent=True))
    user = profile.get_or_create_user(g.user_id, g.token_email)
    profile.update_profile(user, fields)
    session.commit()
    return profile.profile_dict(user)


@bp.delete("")
@require_auth
def delete_me():
    profile.delete_user(g.user_id)
    session.commit()
    return "", 204


@bp.put("/plan")
@require_auth
def put_plan():
    plan = profile.validate_plan(request.get_json(silent=True))
    user = profile.get_or_create_user(g.user_id, g.token_email)
    user.plan = plan
    session.commit()
    return profile.profile_dict(user)
