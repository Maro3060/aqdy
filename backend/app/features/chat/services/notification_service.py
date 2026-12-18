from typing import Literal

# Mock functions for cross-feature dependencies until owners' code merges.
# Refer to docs/architecture.md "Shared backend functions" for signatures.

def check_and_count(user_id: str, kind: Literal["scan", "export"]) -> None:
    # TODO: Implement/call app.features.me.services.limits.check_and_count
    pass

def send_to_user(user_id: str, data: dict[str, str], notification: dict | None = None) -> None:
    # TODO: Implement/call app.features.notifications.services.fcm.send_to_user
    pass

def add_notification(user_id: str, type: str, chat_id: str, reminder_id: str | None = None) -> str:
    # TODO: Implement/call app.features.notifications.services.fcm.add_notification
    return "mock-notification-id"
