"""Dispatch due reminders to FCM (docs/api-contract.md, Reminders -> Sending)."""

from __future__ import annotations

from datetime import datetime, timezone
import hmac
import logging
import os
import threading

from flask import Flask
from sqlalchemy import select, update

from app.core.db import session
from app.core.errors import ApiError
from app.features.me.models import User
from app.features.reminders.models import Reminder
from app.features.reminders.services.notifications import add_notification, send_to_user

logger = logging.getLogger(__name__)

SECRET_ENV = "REMINDERS_DISPATCH_SECRET"

# In-process dispatch loop (R4 Option B): run every 5 minutes (docs/api-contract.md: tunable).
DEFAULT_DISPATCH_INTERVAL_SECONDS = 5 * 60
_LOOP_EXTENSION_KEY = "reminders_dispatch_loop"
_loop_lock = threading.Lock()

# Visible push text in the user's locale (`users.locale`): dispatch is triggered by an
# external scheduler, not a user request with an `Accept-Language` header. The app builds the
# feed text itself.
_PUSH_TEXT = {
    "en": ("Reminder", 'Your reminder "{name}" is due.'),
    "ar": ("تذكير", 'حان موعد تذكيرك "{name}".'),
}


def require_dispatch_secret(header_value: str | None) -> None:
    """Reject unless X-Dispatch-Secret matches REMINDERS_DISPATCH_SECRET. Fails closed when unset."""
    expected = os.environ.get(SECRET_ENV, "").strip()
    if not expected or not header_value:
        raise ApiError(401, "unauthorized", "Invalid dispatch secret")
    if not hmac.compare_digest(header_value.encode("utf-8"), expected.encode("utf-8")):
        raise ApiError(401, "unauthorized", "Invalid dispatch secret")


def _push_message(locale: str | None, name: str) -> dict:
    title, body = _PUSH_TEXT.get(locale or "", _PUSH_TEXT["en"])
    return {"title": title, "body": body.format(name=name)}


def dispatch_due_reminders() -> int:
    """Send due reminders and return how many were claimed.

    Each reminder is claimed atomically (sent=false -> true, committed) before notifying, so
    overlapping scheduler calls cannot send the same reminder twice.
    """
    now = datetime.now(timezone.utc)
    rows = session.execute(
        select(
            Reminder.id,
            Reminder.user_id,
            Reminder.chat_id,
            Reminder.name,
            User.locale,
        )
        .join(User, User.id == Reminder.user_id)
        .where(Reminder.sent.is_(False), Reminder.remind_at <= now)
        .order_by(Reminder.remind_at.asc(), Reminder.id.asc())
    ).all()

    dispatched = 0
    for reminder_id, user_id, chat_id, name, locale in rows:
        claimed = session.execute(
            update(Reminder)
            .where(Reminder.id == reminder_id, Reminder.sent.is_(False))
            .values(sent=True)
        ).rowcount
        session.commit()
        if claimed != 1:
            continue

        dispatched += 1
        try:
            notification_id = add_notification(
                user_id, "reminder_due", str(chat_id), str(reminder_id)
            )
            send_to_user(
                user_id,
                {
                    "type": "reminder_due",
                    "chat_id": str(chat_id),
                    "reminder_id": str(reminder_id),
                    "notification_id": notification_id,
                },
                notification=_push_message(locale, name),
            )
        except Exception as e:
            # Clear any failed transaction so the next reminder can still be claimed/sent.
            # The claim was already committed, so the reminder stays sent.
            session.rollback()
            # Log ids and the exception type only: never reminder names or contract text.
            logger.error(
                "reminder %s: notification failed: %s", reminder_id, type(e).__name__
            )

    return dispatched


def _dispatch_loop(
    app: Flask,
    interval_seconds: float,
    stop_event: threading.Event,
) -> None:
    """Run dispatch once, then every `interval_seconds` until `stop_event` is set.

    Any failure is logged by exception type only and never stops later runs.
    """
    while not stop_event.is_set():
        try:
            with app.app_context():
                dispatched = dispatch_due_reminders()
            logger.info("reminders dispatch: dispatched %s", dispatched)
        except Exception as exc:
            # Log the exception type only: never reminder names, contract text or secrets.
            logger.error("reminders dispatch loop failed: %s", type(exc).__name__)
        finally:
            # Background threads have their own scoped session; clear it after each run.
            session.remove()
        if stop_event.wait(interval_seconds):
            return


def start_dispatch_loop(
    app: Flask,
    interval_seconds: float = DEFAULT_DISPATCH_INTERVAL_SECONDS,
    *,
    stop_event: threading.Event | None = None,
) -> threading.Thread | None:
    """Start one in-process reminder dispatch loop per app (R4 Option B).

    Returns the started background thread, or None if a live loop already exists for `app`.
    The thread is a daemon so it exits with the process; pass `stop_event` to stop it early.
    """
    with _loop_lock:
        existing = app.extensions.get(_LOOP_EXTENSION_KEY)
        if isinstance(existing, threading.Thread) and existing.is_alive():
            return None
        stop = stop_event if stop_event is not None else threading.Event()
        thread = threading.Thread(
            target=_dispatch_loop,
            args=(app, interval_seconds, stop),
            name="reminders-dispatch",
            daemon=True,
        )
        app.extensions[_LOOP_EXTENSION_KEY] = thread
        thread.start()
        return thread
