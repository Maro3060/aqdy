"""FCM pushes and notification-feed rows shared with other backend features."""

import logging
import uuid

from firebase_admin import messaging
from sqlalchemy import delete, select

from app.core import auth
from app.core.db import session
from app.features.notifications.models import Device, Notification

logger = logging.getLogger(__name__)

MAX_TOKENS_PER_MULTICAST = 500


def firebase_app():
    """The shared Firebase Admin app (kept patchable through `app.core.auth`)."""
    return auth.firebase_app()


def add_notification(
    user_id: str,
    type: str,
    chat_id: str,
    reminder_id: str | None = None,
) -> str:
    """Adds a notification to the feed, commits it and returns its UUID string."""
    notification_id = uuid.uuid4()
    session.add(
        Notification(
            id=notification_id,
            user_id=user_id,
            type=type,
            chat_id=uuid.UUID(str(chat_id)),
            reminder_id=uuid.UUID(str(reminder_id)) if reminder_id is not None else None,
            read=False,
        )
    )
    session.commit()
    return str(notification_id)


def send_to_user(
    user_id: str,
    data: dict[str, str],
    notification: dict | None = None,
) -> None:
    """Sends an FCM push to every device of the user.

    `notification`, when given, is `{"title": str, "body": str}`; callers supply the
    localized visible text. Delivery failures for individual tokens are logged by count
    only (never tokens or text) so other devices still receive the push.
    """
    tokens = list(
        session.scalars(
            select(Device.token)
            .where(Device.user_id == user_id)
            .order_by(Device.token)
        )
    )
    if not tokens:
        return

    visible = None
    if notification is not None:
        visible = messaging.Notification(
            title=notification["title"], body=notification["body"]
        )
    app = firebase_app()

    stale_tokens: list[str] = []
    for start in range(0, len(tokens), MAX_TOKENS_PER_MULTICAST):
        chunk = tokens[start : start + MAX_TOKENS_PER_MULTICAST]
        message = messaging.MulticastMessage(
            tokens=chunk,
            data=dict(data),
            notification=visible,
        )
        response = messaging.send_each_for_multicast(message, app=app)
        responses = getattr(response, "responses", None) or []
        stale_tokens.extend(
            token
            for token, result in zip(chunk, responses)
            if isinstance(getattr(result, "exception", None), messaging.UnregisteredError)
        )
        failed = response.failure_count
        if failed:
            logger.warning(
                "FCM push failed for %d of %d devices of user %s",
                failed,
                len(chunk),
                user_id,
            )

    if stale_tokens:
        session.execute(
            delete(Device).where(
                Device.user_id == user_id,
                Device.token.in_(stale_tokens),
            )
        )
        session.commit()
        logger.info(
            "FCM removed %d unregistered devices of user %s",
            len(stale_tokens),
            user_id,
        )
