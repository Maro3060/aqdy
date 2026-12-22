"""POST /v1/chats -> job -> GET /v1/jobs/{id}/events on the test database (real SQL, Gemini mocked).
Jobs run inline: the db fixture shares one connection, which a background thread must not use."""

import io
import json
from unittest.mock import patch

import pytest

from app.features.chat.models import Analysis, Job, Message
from app.features.chat.services import JobRunner
from app.features.me.models import User

ANALYSIS = {
    "schema_version": 1, "prompt_version": "analysis-1", "contract_title": "Lease",
    "contract_type": "rental", "contract_language": "en", "user_side": None, "risk_level": "caution",
    "summary": "s", "parties": [], "party_balance": {"favors": "balanced", "reason": "r"},
    "flagged_clauses": [], "key_dates": [], "explanation_md": "Explained.",
}


@pytest.fixture
def inline_jobs():
    with patch.object(JobRunner, "start", side_effect=lambda job_id, gs=None: JobRunner.run_job(job_id, gs)):
        yield


def _events(body):
    out = []
    for block in body.strip().split("\n\n"):
        lines = dict(line.split(": ", 1) for line in block.splitlines())
        out.append((lines["event"], json.loads(lines["data"])))
    return out


def test_analysis_then_follow_up_streams_contract_events(client, db, fake_firebase, auth_header, inline_jobs):
    db.add(User(id="user-1"))
    db.commit()

    with patch("app.features.chat.routes.gemini_service") as gs:
        gs.analyze_contract.return_value = dict(ANALYSIS)
        gs.follow_up.return_value = "Answer."
        r = client.post("/v1/chats", headers=auth_header, content_type="multipart/form-data",
                        data={"files": (io.BytesIO(b"%PDF-1.4 test"), "a.pdf")})
        assert r.status_code == 202
        created = r.get_json()

        r = client.post(f"/v1/chats/{created['chat_id']}/messages", headers=auth_header,
                        content_type="multipart/form-data", data={"text": "Why?"})
        assert r.status_code == 202
        follow = r.get_json()

    db.expire_all()
    job = db.get(Job, created["job_id"])
    assert job.status == "completed"
    analysis = db.query(Analysis).filter_by(chat_id=job.chat_id).one()
    assistant = db.get(Message, analysis.message_id)
    assert (assistant.role, assistant.kind) == ("assistant", "analysis")

    events = _events(client.get(f"/v1/jobs/{created['job_id']}/events", headers=auth_header).get_data(as_text=True))
    assert [e for e, _ in events] == ["risk", "key_dates", "explanation", "done"]
    assert events[-1][1] == {"analysis_id": str(analysis.id), "message_id": str(assistant.id)}

    events = _events(client.get(f"/v1/jobs/{follow['job_id']}/events", headers=auth_header).get_data(as_text=True))
    assert [e for e, _ in events] == ["answer", "done"]
    assert events[0][1] == {"md": "Answer."}

    # A finished job is not run again.
    with patch("app.features.chat.routes.gemini_service") as gs:
        JobRunner.run_job(created["job_id"], gs)
        gs.analyze_contract.assert_not_called()


def test_two_follow_ups_in_one_chat_each_stream_their_own_answer(client, db, fake_firebase, auth_header,
                                                                 inline_jobs):
    db.add(User(id="user-1"))
    db.commit()

    with patch("app.features.chat.routes.gemini_service") as gs:
        gs.analyze_contract.return_value = dict(ANALYSIS)
        chat_id = client.post("/v1/chats", headers=auth_header, content_type="multipart/form-data",
                              data={"files": (io.BytesIO(b"%PDF-1.4 test"), "a.pdf")}).get_json()["chat_id"]
        gs.follow_up.side_effect = ["First answer.", "Second answer."]
        job_ids = [
            client.post(f"/v1/chats/{chat_id}/messages", headers=auth_header, content_type="multipart/form-data",
                        data={"text": q}).get_json()["job_id"]
            for q in ("One?", "Two?")
        ]

    answers = [
        _events(client.get(f"/v1/jobs/{j}/events", headers=auth_header).get_data(as_text=True))[0][1]["md"]
        for j in job_ids
    ]
    assert answers == ["First answer.", "Second answer."]


def test_failed_analysis_refunds_scan_in_db(client, db, fake_firebase, auth_header, inline_jobs):
    db.add(User(id="user-1"))
    db.commit()

    with patch("app.features.chat.routes.gemini_service") as gs:
        gs.analyze_contract.side_effect = RuntimeError("boom")
        r = client.post("/v1/chats", headers=auth_header, content_type="multipart/form-data",
                        data={"files": (io.BytesIO(b"%PDF-1.4 test"), "a.pdf")})
        assert r.status_code == 202
        created = r.get_json()

    db.expire_all()
    job = db.get(Job, created["job_id"])
    assert (job.status, job.error_code) == ("failed", "ai_failed")
    assert client.get("/v1/me", headers=auth_header).get_json()["usage"]["scans"] == 0
    assert client.get(f"/v1/chats/{created['chat_id']}", headers=auth_header).get_json()["title"] is None


def test_completed_analysis_keeps_scan_count_in_db(client, db, fake_firebase, auth_header, inline_jobs):
    db.add(User(id="user-1"))
    db.commit()

    with patch("app.features.chat.routes.gemini_service") as gs:
        gs.analyze_contract.return_value = dict(ANALYSIS)
        r = client.post("/v1/chats", headers=auth_header, content_type="multipart/form-data",
                        data={"files": (io.BytesIO(b"%PDF-1.4 test"), "a.pdf")})
        assert r.status_code == 202
        created = r.get_json()

    db.expire_all()
    job = db.get(Job, created["job_id"])
    assert job.status == "completed"
    assert client.get("/v1/me", headers=auth_header).get_json()["usage"]["scans"] == 1
    assert client.get(f"/v1/chats/{created['chat_id']}", headers=auth_header).get_json()["title"] == "Lease"


def test_completed_analysis_creates_notification_row_in_db(client, db, fake_firebase, auth_header, inline_jobs):
    from app.features.notifications.models import Notification

    db.add(User(id="user-1", locale="en"))
    db.commit()

    with patch("app.features.chat.routes.gemini_service") as gs, \
         patch("app.features.chat.services.send_to_user") as send:
        gs.analyze_contract.return_value = dict(ANALYSIS)
        r = client.post("/v1/chats", headers=auth_header, content_type="multipart/form-data",
                        data={"files": (io.BytesIO(b"%PDF-1.4 test"), "a.pdf")})
        assert r.status_code == 202
        created = r.get_json()

    db.expire_all()
    notif = db.query(Notification).filter_by(user_id="user-1").one()
    assert notif.type == "analysis_done"
    assert str(notif.chat_id) == created["chat_id"]
    assert notif.read is False
    send.assert_called_once()
    args, kwargs = send.call_args
    assert args == ("user-1", {"type": "analysis_done", "chat_id": created["chat_id"], "notification_id": str(notif.id)})
    assert kwargs["notification"]["title"]
    assert kwargs["notification"]["body"]
