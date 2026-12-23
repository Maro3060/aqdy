"""Lazy calls into the notifications feature's FCM service (N1).

The notifications FCM module (docs/architecture.md, "Shared backend functions") may not be merged
yet. Importing lazily keeps this feature importable until then; tests replace these two names in
`app.features.reminders.services.dispatch`.
"""


def add_notification(
    user_id: str, type: str, chat_id: str, reminder_id: str | None = None
) -> str:
    from app.features.notifications.services.fcm import add_notification as _add_notification

    return _add_notification(user_id, type, chat_id, reminder_id)


def send_to_user(
    user_id: str, data: dict[str, str], notification: dict | None = None
) -> None:
    from app.features.notifications.services.fcm import send_to_user as _send_to_user

    _send_to_user(user_id, data, notification)
