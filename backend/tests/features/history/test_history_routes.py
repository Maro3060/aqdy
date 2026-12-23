"""/v1/chats history routes on the real test database (docs/api-contract.md, "History")."""

import uuid
from datetime import datetime, timedelta, timezone

import pytest

from app.features.chat.models import Analysis, Chat, Message
from app.features.me.models import User
from app.features.notifications.models import Notification
from app.features.reminders.models import Reminder

UID = "user-1"
OTHER_UID = "user-2"


def _id(n: int) -> uuid.UUID:
    return uuid.UUID(int=n)


def _at(day: int, hour: int = 12, minute: int = 0, second: int = 0) -> datetime:
    return datetime(2026, 12, day, hour, minute, second, tzinfo=timezone.utc)


def _analysis_data(
    *,
    title: str = "Contract",
    summary: str = "Summary",
    quote: str = "",
    issue: str = "",
    explanation: str = "",
) -> dict:
    return {
        "contract_title": title,
        "contract_type": "rental",
        "contract_language": "en",
        "user_side": None,
        "risk_level": "safe",
        "summary": summary,
        "parties": [],
        "party_balance": {"favors": "balanced", "reason": "r"},
        "flagged_clauses": (
            [{"quote": quote, "issue": issue, "severity": "low"}] if quote or issue else []
        ),
        "key_dates": [],
        "explanation_md": explanation,
    }


def _chat(
    db,
    n: int,
    *,
    user: str = UID,
    updated_at: datetime | None = None,
    title: str | None = None,
) -> Chat:
    chat = Chat(
        id=_id(n),
        user_id=user,
        title=title,
        created_at=_at(1),
        updated_at=updated_at or _at(10),
    )
    db.add(chat)
    db.flush()
    return chat


def _analysis(
    db,
    chat: Chat,
    *,
    title: str = "Contract",
    risk: str = "safe",
    contract_type: str = "rental",
    summary: str = "Summary",
    quote: str = "",
    issue: str = "",
    explanation: str = "",
    created_at: datetime | None = None,
) -> Analysis:
    message = Message(
        chat_id=chat.id,
        role="assistant",
        kind="analysis",
        created_at=created_at or _at(10),
    )
    db.add(message)
    db.flush()
    analysis = Analysis(
        chat_id=chat.id,
        message_id=message.id,
        schema_version="1",
        prompt_version="analysis-1",
        data=_analysis_data(
            title=title, summary=summary, quote=quote, issue=issue, explanation=explanation
        ),
        risk_level=risk,
        contract_type=contract_type,
        created_at=created_at or _at(10),
    )
    db.add(analysis)
    db.flush()
    return analysis


@pytest.fixture
def api(client, fake_firebase, auth_header, db):
    class Api:
        def get(self, path="/v1/chats"):
            return client.get(path, headers=auth_header)

        def delete(self, path):
            return client.delete(path, headers=auth_header)

    return Api()


def _items(resp):
    assert resp.status_code == 200, resp.get_data(as_text=True)
    return resp.get_json()["items"]


# --- auth --------------------------------------------------------------------------------------------


def test_list_and_delete_need_a_token(client, fake_firebase):
    for resp in (client.get("/v1/chats"), client.delete(f"/v1/chats/{_id(1)}")):
        assert resp.status_code == 401
        assert resp.get_json()["error"]["code"] == "unauthorized"


# --- list --------------------------------------------------------------------------------------------


def test_list_returns_only_the_callers_chats_newest_first(api, db):
    db.add(User(id=UID))
    db.add(User(id=OTHER_UID))
    db.flush()
    _chat(db, 1, updated_at=_at(17, 10))
    _chat(db, 2, updated_at=_at(17, 12))
    _chat(db, 3, user=OTHER_UID, updated_at=_at(17, 13))
    db.commit()  # a savepoint: the request teardown must not roll back the setup

    body = api.get().get_json()
    assert [item["chat_id"] for item in body["items"]] == [str(_id(2)), str(_id(1))]
    assert body["next_cursor"] is None


def test_list_uses_chat_title_and_latest_analysis_for_risk_and_type(api, db):
    db.add(User(id=UID))
    db.flush()
    chat = _chat(db, 1, title="Current chat title")
    _analysis(db, chat, title="Old title", risk="safe", contract_type="employment", created_at=_at(9))
    _analysis(db, chat, title="Latest title", risk="danger", contract_type="rental", created_at=_at(10))
    db.commit()

    item = _items(api.get())[0]
    assert item == {
        "chat_id": str(_id(1)),
        "title": "Current chat title",
        "risk_level": "danger",
        "contract_type": "rental",
        "updated_at": "2026-12-10T12:00:00Z",
    }


def test_list_has_null_fields_while_the_first_analysis_is_missing(api, db):
    db.add(User(id=UID))
    db.flush()
    _chat(db, 1)
    db.commit()

    item = _items(api.get())[0]
    assert (item["title"], item["risk_level"], item["contract_type"]) == (None, None, None)


def test_title_is_consistent_across_history_chat_and_reminders(api, client, db, auth_header):
    db.add(User(id=UID))
    db.flush()
    chat = _chat(db, 1, title="Lease agreement")
    chat_id = chat.id
    _analysis(db, chat, title="Lease agreement")
    db.add(Reminder(user_id=UID, chat_id=chat_id, name="Renew lease",
                    remind_at=datetime.now(timezone.utc) + timedelta(days=1)))
    db.commit()

    history_title = _items(api.get())[0]["title"]
    chat_title = client.get(
        f"/v1/chats/{chat_id}", headers=auth_header
    ).get_json()["title"]
    reminders_resp = client.get("/v1/reminders", headers=auth_header)
    assert reminders_resp.status_code == 200
    reminder_title = reminders_resp.get_json()["items"][0]["chat_title"]

    assert history_title == chat_title == reminder_title == "Lease agreement"


def test_q_searches_the_latest_analysis_title_and_content(api, db):
    db.add(User(id=UID))
    db.flush()
    title_chat = _chat(db, 1, updated_at=_at(17, 10))
    summary_chat = _chat(db, 2, updated_at=_at(17, 11))
    quote_chat = _chat(db, 3, updated_at=_at(17, 12))
    issue_chat = _chat(db, 4, updated_at=_at(17, 13))
    explanation_chat = _chat(db, 5, updated_at=_at(17, 14))
    miss_chat = _chat(db, 6, updated_at=_at(17, 15))
    _analysis(db, title_chat, title="Deposit agreement")
    _analysis(db, summary_chat, summary="A deposit is required")
    _analysis(db, quote_chat, quote="The deposit is refundable")
    _analysis(db, issue_chat, issue="Deposit is too high")
    _analysis(db, explanation_chat, explanation="This deposit clause is unfair")
    _analysis(db, miss_chat, summary="Nothing relevant")
    db.commit()

    assert [i["chat_id"] for i in _items(api.get("/v1/chats?q=deposit"))] == [
        str(_id(5)), str(_id(4)), str(_id(3)), str(_id(2)), str(_id(1)),
    ]
    assert _items(api.get("/v1/chats?q=DEPOSIT")) == _items(api.get("/v1/chats?q=deposit"))


def test_q_does_not_match_json_keys_or_other_analysis_fields(api, db):
    db.add(User(id=UID))
    db.flush()
    chat = _chat(db, 1)
    _analysis(
        db,
        chat,
        title="Lease",
        summary="Plain summary",
        quote="Pay on time",
        issue="Late fee",
        explanation="Nothing unusual",
    )
    db.commit()

    for term in (
        "flagged_clauses",
        "severity",
        "quote",
        "issue",
        "contract_type",
        "rental",
        "low",
        "party_balance",
        "explanation_md",
    ):
        assert _items(api.get(f"/v1/chats?q={term}")) == [], term


def test_q_ignores_older_analyses(api, db):
    db.add(User(id=UID))
    db.flush()
    chat = _chat(db, 1)
    _analysis(db, chat, summary="deposit", created_at=_at(9))
    _analysis(db, chat, summary="no match", created_at=_at(10))
    db.commit()

    assert _items(api.get("/v1/chats?q=deposit")) == []


def test_risk_and_type_filter_the_latest_analysis_only_and_are_repeatable(api, db):
    db.add(User(id=UID))
    db.flush()
    danger_rental = _chat(db, 1, updated_at=_at(17, 10))
    safe_employment = _chat(db, 2, updated_at=_at(17, 11))
    no_analysis = _chat(db, 3, updated_at=_at(17, 12))
    danger_id, safe_id, no_analysis_id = danger_rental.id, safe_employment.id, no_analysis.id
    _analysis(db, danger_rental, risk="safe", contract_type="employment", created_at=_at(9))
    _analysis(db, danger_rental, risk="danger", contract_type="rental", created_at=_at(10))
    _analysis(db, safe_employment, risk="safe", contract_type="employment", created_at=_at(10))
    db.commit()

    assert [i["chat_id"] for i in _items(api.get("/v1/chats?risk=danger"))] == [str(danger_id)]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?type=employment"))] == [str(safe_id)]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?risk=safe&risk=danger"))] == [
        str(safe_id), str(danger_id)
    ]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?type=rental&type=employment"))] == [
        str(safe_id), str(danger_id)
    ]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?risk=safe"))] == [str(safe_id)]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?risk=danger&type=employment"))] == []


def test_from_and_to_are_inclusive_utc_days_on_updated_at(api, db):
    db.add(User(id=UID))
    db.flush()
    _chat(db, 1, updated_at=_at(16, 23, 59, 59))
    _chat(db, 2, updated_at=_at(17, 0, 0, 0))
    _chat(db, 3, updated_at=_at(17, 23, 59, 59))
    _chat(db, 4, updated_at=_at(18, 0, 0, 0))
    db.commit()

    assert [i["chat_id"] for i in _items(api.get("/v1/chats?from=2026-12-17&to=2026-12-17"))] == [
        str(_id(3)), str(_id(2))
    ]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?from=2026-12-18"))] == [str(_id(4))]
    assert [i["chat_id"] for i in _items(api.get("/v1/chats?to=2026-12-16"))] == [str(_id(1))]


@pytest.mark.parametrize("value", ["2026-13-01", "2026-02-30", "yesterday", ""])
def test_invalid_dates_are_validation_errors(api, db, value):
    resp = api.get(f"/v1/chats?from={value}")
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


@pytest.mark.parametrize("query", ["risk=high", "risk=", "type=unknown", "type="])
def test_invalid_risk_and_type_filters_are_validation_errors(api, db, query):
    resp = api.get(f"/v1/chats?{query}")
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


def test_limit_defaults_to_20_and_max_is_50(api, db):
    db.add(User(id=UID))
    db.flush()
    for n in range(1, 22):
        _chat(db, n, updated_at=_at(17, 0, n))
    db.commit()

    first = api.get().get_json()
    assert len(first["items"]) == 20
    assert first["next_cursor"] is not None

    all_items = api.get("/v1/chats?limit=50").get_json()
    assert len(all_items["items"]) == 21
    assert all_items["next_cursor"] is None


@pytest.mark.parametrize("value", ["0", "-1", "51", "abc", "1.5", " 2", ""])
def test_invalid_limits_are_validation_errors(api, db, value):
    resp = api.get(f"/v1/chats?limit={value}")
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


def test_cursor_pages_without_duplicates_or_skips(api, db):
    db.add(User(id=UID))
    db.flush()
    for n in range(1, 5):
        _chat(db, n, updated_at=_at(17, 0, n))
    db.commit()

    seen = []
    cursor = None
    while True:
        path = "/v1/chats?limit=2" + (f"&cursor={cursor}" if cursor else "")
        body = api.get(path).get_json()
        seen.extend(item["chat_id"] for item in body["items"])
        cursor = body["next_cursor"]
        if cursor is None:
            break

    assert seen == [str(_id(4)), str(_id(3)), str(_id(2)), str(_id(1))]


def test_cursor_is_tied_to_position_not_to_filters(api, db):
    db.add(User(id=UID))
    db.flush()
    first = _chat(db, 1, updated_at=_at(17, 0, 1))
    second = _chat(db, 2, updated_at=_at(17, 0, 2))
    first_id, second_id = first.id, second.id
    _analysis(db, first, summary="deposit")
    _analysis(db, second, summary="no match")
    db.commit()

    page = api.get("/v1/chats?limit=1").get_json()
    assert page["items"][0]["chat_id"] == str(second_id)

    # The old cursor is still accepted after the filters change; the client resets only its own page.
    resp = api.get(f"/v1/chats?limit=1&q=deposit&cursor={page['next_cursor']}")
    assert resp.status_code == 200
    assert [i["chat_id"] for i in resp.get_json()["items"]] == [str(first_id)]


@pytest.mark.parametrize("cursor", ["not-a-cursor", "e30", "eyJ1cGRhdGVkX2F0IjogImJhZCJ9"])
def test_garbled_cursor_is_a_validation_error(api, db, cursor):
    resp = api.get(f"/v1/chats?cursor={cursor}")
    assert resp.status_code == 400
    assert resp.get_json()["error"]["code"] == "validation_failed"


# --- delete ------------------------------------------------------------------------------------------


def test_delete_removes_the_chat_and_cascades(api, db):
    db.add(User(id=UID))
    db.flush()
    chat = _chat(db, 1)
    analysis = _analysis(db, chat)
    message_id = analysis.message_id
    analysis_id = analysis.id
    reminder = Reminder(user_id=UID, chat_id=chat.id, name="Check", remind_at=_at(20))
    db.add(reminder)
    db.flush()
    notification = Notification(
        user_id=UID, type="analysis_done", chat_id=chat.id, reminder_id=None
    )
    db.add(notification)
    db.flush()
    reminder_id = reminder.id
    notification_id = notification.id
    chat_id = chat.id
    db.commit()

    resp = api.delete(f"/v1/chats/{chat_id}")
    assert resp.status_code == 204

    db.expire_all()
    assert db.get(Chat, chat_id) is None
    assert db.get(Message, message_id) is None
    assert db.get(Analysis, analysis_id) is None
    assert db.get(Reminder, reminder_id) is None
    assert db.get(Notification, notification_id) is None


def test_delete_unknown_or_foreign_chat_is_not_found(api, db):
    db.add(User(id=UID))
    db.add(User(id=OTHER_UID))
    db.flush()
    foreign = _chat(db, 1, user=OTHER_UID)
    foreign_id = foreign.id
    db.commit()

    assert api.delete(f"/v1/chats/{_id(99)}").status_code == 404
    assert api.delete(f"/v1/chats/{foreign_id}").status_code == 404
    db.expire_all()
    assert db.get(Chat, foreign_id) is not None
