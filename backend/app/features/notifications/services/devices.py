"""Device tokens for FCM pushes: validate, register/move and remove."""

from sqlalchemy import delete
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.sql import func

from app.core.db import session
from app.core.errors import ApiError
from app.features.notifications.models import Device

PLATFORMS = ("android", "ios")
MAX_TOKEN_LENGTH = 512


def _invalid(message: str) -> ApiError:
    return ApiError(400, "validation_failed", message)


def validate_device(body) -> tuple[str, str]:
    """Returns `(token, platform)`, or raises 400 validation_failed."""
    if not isinstance(body, dict) or set(body) != {"token", "platform"}:
        raise _invalid("Body must be a JSON object with token and platform")
    token = body["token"]
    if (
        not isinstance(token, str)
        or not token.strip()
        or len(token) > MAX_TOKEN_LENGTH
    ):
        raise _invalid(
            f"token must be a non-empty string of at most {MAX_TOKEN_LENGTH} characters"
        )
    platform = body["platform"]
    if platform not in PLATFORMS:
        raise _invalid("platform must be android or ios")
    return token, platform


def register_device(user_id: str, token: str, platform: str) -> None:
    """Stores the token for the user. An existing token moves to the caller."""
    statement = insert(Device).values(
        token=token, user_id=user_id, platform=platform
    )
    session.execute(
        statement.on_conflict_do_update(
            index_elements=[Device.token],
            set_={
                "user_id": user_id,
                "platform": platform,
                "updated_at": func.now(),
            },
        )
    )


def remove_device(user_id: str, token: str) -> None:
    """Deletes the token only if it belongs to the caller; otherwise no-op."""
    session.execute(
        delete(Device).where(Device.token == token, Device.user_id == user_id)
    )
