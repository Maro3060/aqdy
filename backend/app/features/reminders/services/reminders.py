"""Service layer for /v1/reminders CRUD."""

from __future__ import annotations

import base64
import binascii
from datetime import datetime, timezone
import json
import uuid

from sqlalchemy import and_, or_, select

from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Chat
from app.features.reminders.models import Reminder

DEFAULT_LIMIT = 20
MAX_LIMIT = 50
MAX_NAME_LENGTH = 100
_VALID_STATUSES = frozenset({"upcoming", "past"})
_POST_FIELDS = frozenset({"name", "chat_id", "remind_at"})
_PATCH_FIELDS = frozenset({"name", "remind_at"})


def _format_utc(dt: datetime) -> str:
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc).isoformat().replace("+00:00", "Z")


def _serialize_reminder(reminder: Reminder, chat_title: str | None) -> dict:
    return {
        "reminder_id": str(reminder.id),
        "name": reminder.name,
        "chat_id": str(reminder.chat_id),
        "chat_title": chat_title,
        "remind_at": _format_utc(reminder.remind_at),
        "sent": reminder.remind_at <= datetime.now(timezone.utc),
        "created_at": _format_utc(reminder.created_at),
    }


def _parse_name(value: object) -> str:
    if not isinstance(value, str):
        raise ApiError(400, "validation_failed", "name must be a string")
    stripped = value.strip()
    if not stripped or len(stripped) > MAX_NAME_LENGTH:
        raise ApiError(
            400, "validation_failed", f"name must be 1-{MAX_NAME_LENGTH} characters"
        )
    return stripped


def _parse_chat_id(value: object) -> uuid.UUID:
    if not isinstance(value, str):
        raise ApiError(400, "validation_failed", "chat_id must be a UUID string")
    try:
        return uuid.UUID(value)
    except ValueError:
        raise ApiError(400, "validation_failed", "chat_id must be a valid UUID") from None


def _parse_remind_at(value: object) -> datetime:
    if not isinstance(value, str):
        raise ApiError(400, "validation_failed", "remind_at must be an ISO 8601 string")
    try:
        parsed = datetime.fromisoformat(value)
    except ValueError:
        raise ApiError(400, "validation_failed", "remind_at must be a valid ISO 8601 timestamp") from None
    if parsed.tzinfo is None or parsed.utcoffset() is None:
        raise ApiError(400, "validation_failed", "remind_at must include a timezone offset")
    utc_dt = parsed.astimezone(timezone.utc)
    if utc_dt <= datetime.now(timezone.utc):
        raise ApiError(400, "validation_failed", "remind_at must be in the future")
    return utc_dt


def _parse_reminder_id(reminder_id: str) -> uuid.UUID:
    try:
        return uuid.UUID(reminder_id)
    except ValueError:
        raise ApiError(404, "not_found", "Reminder not found") from None


def _encode_cursor(remind_at: datetime, reminder_id: uuid.UUID) -> str:
    payload = json.dumps(
        {"t": _format_utc(remind_at), "id": str(reminder_id)},
        separators=(",", ":"),
    ).encode("utf-8")
    return base64.urlsafe_b64encode(payload).decode("ascii").rstrip("=")


def _decode_cursor(cursor: str) -> tuple[datetime, uuid.UUID]:
    try:
        padding = "=" * (-len(cursor) % 4)
        raw = base64.urlsafe_b64decode((cursor + padding).encode("ascii"))
        data = json.loads(raw.decode("utf-8"))
        if (
            not isinstance(data, dict)
            or set(data.keys()) != {"t", "id"}
            or not isinstance(data["t"], str)
            or not isinstance(data["id"], str)
        ):
            raise ValueError("invalid cursor payload")
        remind_at = datetime.fromisoformat(data["t"])
        if remind_at.tzinfo is None or remind_at.utcoffset() is None:
            raise ValueError("cursor timestamp missing timezone")
        reminder_id = uuid.UUID(data["id"])
        return remind_at.astimezone(timezone.utc), reminder_id
    except (binascii.Error, UnicodeDecodeError, json.JSONDecodeError, TypeError, ValueError):
        raise ApiError(400, "validation_failed", "Invalid cursor") from None


def _parse_limit(raw_limit: str | None) -> int:
    if raw_limit is None:
        return DEFAULT_LIMIT
    try:
        limit = int(raw_limit)
    except ValueError:
        raise ApiError(400, "validation_failed", "limit must be an integer") from None
    if limit < 1 or limit > MAX_LIMIT:
        raise ApiError(400, "validation_failed", f"limit must be between 1 and {MAX_LIMIT}")
    return limit


def list_reminders(
    user_id: str,
    *,
    status: str | None = None,
    raw_limit: str | None = None,
    cursor: str | None = None,
) -> dict:
    resolved_status = "upcoming" if status is None else status
    if resolved_status not in _VALID_STATUSES:
        raise ApiError(400, "validation_failed", "status must be upcoming or past")
    limit = _parse_limit(raw_limit)
    cursor_pair = _decode_cursor(cursor) if cursor is not None else None

    stmt = (
        select(Reminder, Chat.title)
        .join(Chat, Chat.id == Reminder.chat_id)
        .where(Reminder.user_id == user_id)
    )
    now = datetime.now(timezone.utc)
    if resolved_status == "upcoming":
        stmt = stmt.where(Reminder.remind_at > now)
        if cursor_pair is not None:
            cursor_at, cursor_id = cursor_pair
            stmt = stmt.where(
                or_(
                    Reminder.remind_at > cursor_at,
                    and_(Reminder.remind_at == cursor_at, Reminder.id > cursor_id),
                )
            )
        stmt = stmt.order_by(Reminder.remind_at.asc(), Reminder.id.asc())
    else:
        stmt = stmt.where(Reminder.remind_at <= now)
        if cursor_pair is not None:
            cursor_at, cursor_id = cursor_pair
            stmt = stmt.where(
                or_(
                    Reminder.remind_at < cursor_at,
                    and_(Reminder.remind_at == cursor_at, Reminder.id < cursor_id),
                )
            )
        stmt = stmt.order_by(Reminder.remind_at.desc(), Reminder.id.desc())

    rows = session.execute(stmt.limit(limit + 1)).all()
    next_cursor = None
    if len(rows) > limit:
        rows = rows[:limit]
        last_reminder, _ = rows[-1]
        next_cursor = _encode_cursor(last_reminder.remind_at, last_reminder.id)

    items = [_serialize_reminder(reminder, chat_title) for reminder, chat_title in rows]
    return {"items": items, "next_cursor": next_cursor}


def create_reminder(user_id: str, payload: object) -> dict:
    if not isinstance(payload, dict):
        raise ApiError(400, "validation_failed", "Request body must be a JSON object")
    keys = set(payload.keys())
    if keys != _POST_FIELDS:
        raise ApiError(400, "validation_failed", "Body must contain only name, chat_id, remind_at")

    name = _parse_name(payload["name"])
    chat_id = _parse_chat_id(payload["chat_id"])
    remind_at = _parse_remind_at(payload["remind_at"])

    chat = session.execute(
        select(Chat).where(Chat.id == chat_id, Chat.user_id == user_id)
    ).scalar_one_or_none()
    if chat is None:
        raise ApiError(404, "not_found", "Chat not found")

    reminder = Reminder(
        user_id=user_id,
        chat_id=chat.id,
        name=name,
        remind_at=remind_at,
        sent=False,
    )
    session.add(reminder)
    session.commit()
    return _serialize_reminder(reminder, chat.title)


def update_reminder(user_id: str, reminder_id: str, payload: object) -> dict:
    rid = _parse_reminder_id(reminder_id)
    if not isinstance(payload, dict):
        raise ApiError(400, "validation_failed", "Request body must be a JSON object")
    keys = set(payload.keys())
    if not keys or not keys.issubset(_PATCH_FIELDS):
        raise ApiError(
            400, "validation_failed", "Body must include name and/or remind_at only"
        )

    updates: dict = {}
    if "name" in payload:
        updates["name"] = _parse_name(payload["name"])
    if "remind_at" in payload:
        updates["remind_at"] = _parse_remind_at(payload["remind_at"])

    row = session.execute(
        select(Reminder, Chat.title)
        .join(Chat, Chat.id == Reminder.chat_id)
        .where(Reminder.id == rid, Reminder.user_id == user_id)
    ).one_or_none()
    if row is None:
        raise ApiError(404, "not_found", "Reminder not found")

    reminder, chat_title = row
    if "name" in updates:
        reminder.name = updates["name"]
    if "remind_at" in updates:
        reminder.remind_at = updates["remind_at"]
        reminder.sent = False

    session.commit()
    return _serialize_reminder(reminder, chat_title)


def delete_reminder(user_id: str, reminder_id: str) -> None:
    rid = _parse_reminder_id(reminder_id)
    reminder = session.execute(
        select(Reminder).where(Reminder.id == rid, Reminder.user_id == user_id)
    ).scalar_one_or_none()
    if reminder is None:
        raise ApiError(404, "not_found", "Reminder not found")

    session.delete(reminder)
    session.commit()
