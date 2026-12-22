"""/v1/chats history routes (docs/api-contract.md, "History")."""

import base64
import binascii
import json
import re
import uuid
from datetime import date, datetime, time, timedelta, timezone
from typing import Any

from flask import g, jsonify, request
from sqlalchemy import and_, func, or_, select
from sqlalchemy.dialects.postgresql import distinct_on

from app.core.auth import require_auth
from app.core.db import session
from app.core.errors import ApiError
from app.features.chat.models import Analysis, Chat
from app.features.history import bp

_RISKS = {"safe", "caution", "danger"}
_TYPES = {
    "employment", "rental", "sale", "service", "loan", "partnership", "nda", "other",
}
_DATE_PATTERN = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def _validation(message: str) -> ApiError:
    return ApiError(400, "validation_failed", message)


def _parse_limit() -> int:
    raw = request.args.get("limit")
    if raw is None:
        return 20
    if not (raw.isascii() and raw.isdigit()):
        raise _validation("limit must be a whole number between 1 and 50")
    value = int(raw)
    if not 1 <= value <= 50:
        raise _validation("limit must be a whole number between 1 and 50")
    return value


def _parse_values(name: str, allowed: set[str]) -> list[str]:
    values = request.args.getlist(name)
    if any(value not in allowed for value in values):
        raise _validation(f"Invalid {name} filter")
    return list(dict.fromkeys(values))


def _parse_date_bound(name: str) -> tuple[datetime | None, bool]:
    raw = request.args.get(name)
    if raw is None:
        return None, False
    if not _DATE_PATTERN.fullmatch(raw):
        raise _validation(f"Invalid {name} date")
    try:
        value = date.fromisoformat(raw)
    except ValueError:
        raise _validation(f"Invalid {name} date") from None
    start = datetime.combine(value, time.min, tzinfo=timezone.utc)
    if name == "to":
        return start + timedelta(days=1), True
    return start, False


def _as_utc(value: datetime) -> datetime:
    if value.tzinfo is None:
        return value.replace(tzinfo=timezone.utc)
    return value.astimezone(timezone.utc)


def _iso_utc(value: datetime) -> str:
    return _as_utc(value).isoformat().replace("+00:00", "Z")


def _encode_cursor(updated_at: datetime, chat_id: uuid.UUID) -> str:
    payload = json.dumps(
        {"updated_at": _as_utc(updated_at).isoformat(), "chat_id": str(chat_id)},
        separators=(",", ":"),
    ).encode("utf-8")
    return base64.urlsafe_b64encode(payload).rstrip(b"=").decode("ascii")


def _decode_cursor(raw: str) -> tuple[datetime, uuid.UUID]:
    """The cursor is only the last item's position; filters are not part of it."""
    try:
        padded = raw + "=" * (-len(raw) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        payload: Any = json.loads(decoded.decode("utf-8"))
        if not isinstance(payload, dict) or set(payload) != {"updated_at", "chat_id"}:
            raise ValueError
        updated_at = datetime.fromisoformat(payload["updated_at"])
        if updated_at.tzinfo is None:
            raise ValueError
        chat_id = uuid.UUID(payload["chat_id"])
        if str(chat_id) != payload["chat_id"]:
            raise ValueError
        return updated_at.astimezone(timezone.utc), chat_id
    except (
        ValueError, TypeError, KeyError, binascii.Error, UnicodeDecodeError, json.JSONDecodeError,
    ):
        raise _validation("Invalid cursor") from None


def _like_pattern(value: str) -> str:
    escaped = value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
    return f"%{escaped}%"


def _latest_analyses():
    """One row per chat: its latest analysis (created_at, then id as a deterministic tie-break)."""
    return (
        select(Analysis)
        .ext(distinct_on(Analysis.chat_id))
        .order_by(Analysis.chat_id, Analysis.created_at.desc(), Analysis.id.desc())
        .subquery("latest_analysis")
    )


def _json_text(column, key: str):
    return func.jsonb_extract_path_text(column, key)


@bp.get("/v1/chats")
@require_auth
def list_chats():
    limit = _parse_limit()
    risks = _parse_values("risk", _RISKS)
    contract_types = _parse_values("type", _TYPES)
    from_at, _ = _parse_date_bound("from")
    to_before, _ = _parse_date_bound("to")
    cursor_raw = request.args.get("cursor")
    cursor = _decode_cursor(cursor_raw) if cursor_raw is not None else None

    latest = _latest_analyses()
    conditions = [Chat.user_id == g.user_id]
    if risks:
        conditions.append(latest.c.risk_level.in_(risks))
    if contract_types:
        conditions.append(latest.c.contract_type.in_(contract_types))
    if from_at is not None:
        conditions.append(Chat.updated_at >= from_at)
    if to_before is not None:
        conditions.append(Chat.updated_at < to_before)

    query_text = request.args.get("q")
    if query_text:
        pattern = _like_pattern(query_text)
        clause = func.jsonb_array_elements(
            func.coalesce(latest.c.data["flagged_clauses"], func.jsonb_build_array())
        ).column_valued("clause")
        clause_match = (
            select(clause)
            .where(
                or_(
                    clause.op("->>")("quote").ilike(pattern, escape="\\"),
                    clause.op("->>")("issue").ilike(pattern, escape="\\"),
                )
            )
            .exists()
        )
        conditions.append(
            or_(
                _json_text(latest.c.data, "contract_title").ilike(pattern, escape="\\"),
                _json_text(latest.c.data, "summary").ilike(pattern, escape="\\"),
                _json_text(latest.c.data, "explanation_md").ilike(pattern, escape="\\"),
                clause_match,
            )
        )

    if cursor is not None:
        cursor_updated_at, cursor_chat_id = cursor
        conditions.append(
            or_(
                Chat.updated_at < cursor_updated_at,
                and_(Chat.updated_at == cursor_updated_at, Chat.id < cursor_chat_id),
            )
        )

    rows = session.execute(
        select(
            Chat.id,
            Chat.updated_at,
            latest.c.data,
            latest.c.risk_level,
            latest.c.contract_type,
        )
        .select_from(Chat)
        .outerjoin(latest, latest.c.chat_id == Chat.id)
        .where(*conditions)
        .order_by(Chat.updated_at.desc(), Chat.id.desc())
        .limit(limit + 1)
    ).all()

    has_more = len(rows) > limit
    rows = rows[:limit]
    next_cursor = None
    if has_more and rows:
        last = rows[-1]
        next_cursor = _encode_cursor(last.updated_at, last.id)

    return jsonify({
        "items": [
            {
                "chat_id": str(row.id),
                "title": (row.data or {}).get("contract_title"),
                "risk_level": row.risk_level,
                "contract_type": row.contract_type,
                "updated_at": _iso_utc(row.updated_at),
            }
            for row in rows
        ],
        "next_cursor": next_cursor,
    })


@bp.delete("/v1/chats/<uuid:chat_id>")
@require_auth
def delete_chat(chat_id: uuid.UUID):
    chat = session.get(Chat, chat_id)
    if chat is None or chat.user_id != g.user_id:
        raise ApiError(404, "not_found", "Chat not found")
    session.delete(chat)
    session.commit()
    return "", 204
