"""Lazy calls into the notifications feature's FCM service (N1).

Importing lazily keeps tests able to patch `app.features.chat.services.add_notification`
and `app.features.chat.services.send_to_user` without pulling Firebase at import time.
"""


def send_to_user(
    user_id: str, data: dict[str, str], notification: dict | None = None
) -> None:
    from app.features.notifications.services.fcm import send_to_user as _send_to_user

    _send_to_user(user_id, data, notification)


def add_notification(
    user_id: str, type: str, chat_id: str, reminder_id: str | None = None
) -> str:
    from app.features.notifications.services.fcm import add_notification as _add_notification

    return _add_notification(user_id, type, chat_id, reminder_id)
