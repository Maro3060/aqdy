"""Notification feed: paging, derived titles, unread count and read state."""

import base64
import binascii
import json
import uuid
from datetime import datetime, timezone
from typing import Any

from sqlalchemy import and_, func, or_, select, update
from sqlalchemy.dialects.postgresql import distinct_on

from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Analysis
from app.features.notifications.models import Notification
from app.features.reminders.models import Reminder

_DEFAULT_LIMIT = 20
_MAX_LIMIT = 50


def _validation(message: str) -> ApiError:
    return ApiError(400, "validation_failed", message)


def parse_limit(raw: str | None) -> int:
    if raw is None:
        return _DEFAULT_LIMIT
    if not (raw.isascii() and raw.isdigit()):
        raise _validation("limit must be a whole number between 1 and 50")
    value = int(raw)
    if not 1 <= value <= _MAX_LIMIT:
        raise _validation("limit must be a whole number between 1 and 50")
    return value


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def _iso_utc(value: datetime) -> str:
    return _as_utc(value).isoformat().replace("+00:00", "Z")


def encode_cursor(created_at: datetime, notification_id: uuid.UUID) -> str:
    payload = json.dumps(
        {
            "created_at": _as_utc(created_at).isoformat(),
            "notification_id": str(notification_id),
        },
        separators=(",", ":"),
    ).encode("utf-8")
    return base64.urlsafe_b64encode(payload).rstrip(b"=").decode("ascii")


def decode_cursor(raw: str) -> tuple[datetime, uuid.UUID]:
    try:
        padded = raw + "=" * (-len(raw) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        payload: Any = json.loads(decoded.decode("utf-8"))
        if not isinstance(payload, dict) or set(payload) != {
            "created_at",
            "notification_id",
        }:
            raise ValueError
        created_at = datetime.fromisoformat(payload["created_at"])
        if created_at.tzinfo is None:
            raise ValueError
        notification_id = uuid.UUID(payload["notification_id"])
        if str(notification_id) != payload["notification_id"]:
            raise ValueError
        return created_at.astimezone(timezone.utc), notification_id
    except (
        ValueError,
        TypeError,
        KeyError,
        binascii.Error,
        UnicodeDecodeError,
        json.JSONDecodeError,
    ):
        raise _validation("Invalid cursor") from None


def _latest_analyses():
    """One row per chat: its latest analysis (created_at, then id as tie-break)."""
    return (
        select(Analysis.chat_id, Analysis.data)
        .ext(distinct_on(Analysis.chat_id))
        .order_by(Analysis.chat_id, Analysis.created_at.desc(), Analysis.id.desc())
        .subquery("latest_analysis")
    )


def list_notifications(
    user_id: str,
    *,
    limit: int = _DEFAULT_LIMIT,
    cursor: tuple[datetime, uuid.UUID] | None = None,
) -> dict:
    latest = _latest_analyses()
    conditions = [Notification.user_id == user_id]
    if cursor is not None:
        cursor_created_at, cursor_id = cursor
        conditions.append(
            or_(
                Notification.created_at < cursor_created_at,
                and_(
                    Notification.created_at == cursor_created_at,
                    Notification.id < cursor_id,
                ),
            )
        )

    rows = session.execute(
        select(
            Notification.id,
            Notification.type,
            Notification.chat_id,
            Notification.reminder_id,
            Notification.read,
            Notification.created_at,
            latest.c.data.label("analysis_data"),
            Reminder.name.label("reminder_name"),
        )
        .outerjoin(latest, latest.c.chat_id == Notification.chat_id)
        .outerjoin(Reminder, Reminder.id == Notification.reminder_id)
        .where(*conditions)
        .order_by(Notification.created_at.desc(), Notification.id.desc())
        .limit(limit + 1)
    ).all()

    has_more = len(rows) > limit
    rows = rows[:limit]
    unread_count = session.scalar(
        select(func.count())
        .select_from(Notification)
        .where(
            Notification.user_id == user_id,
            Notification.read.is_(False),
        )
    )

    items = []
    for row in rows:
        title = None
        if row.type == "analysis_done":
            data = row.analysis_data or {}
            if isinstance(data, dict):
                title = data.get("contract_title")
        elif row.type == "reminder_due":
            title = row.reminder_name

        item = {
            "notification_id": str(row.id),
            "type": row.type,
            "chat_id": str(row.chat_id),
            "title": title,
            "read": bool(row.read),
            "created_at": _iso_utc(row.created_at),
        }
        if row.type == "reminder_due":
            item["reminder_id"] = (
                str(row.reminder_id) if row.reminder_id is not None else None
            )
        items.append(item)

    next_cursor = None
    if has_more and rows:
        last = rows[-1]
        next_cursor = encode_cursor(last.created_at, last.id)

    return {
        "items": items,
        "unread_count": int(unread_count or 0),
        "next_cursor": next_cursor,
    }


def mark_read(user_id: str, notification_id: uuid.UUID) -> None:
    notification = session.get(Notification, notification_id)
    if notification is None or notification.user_id != user_id:
        raise ApiError(404, "not_found", "Notification not found")
    notification.read = True


def mark_all_read(user_id: str) -> None:
    session.execute(
        update(Notification)
        .where(Notification.user_id == user_id, Notification.read.is_(False))
        .values(read=True)
    )
