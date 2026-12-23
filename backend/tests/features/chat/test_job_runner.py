from datetime import datetime, timedelta, timezone
import uuid
from unittest.mock import patch, MagicMock

from app.features.chat.services import JobRunner
from app.features.chat.models import Job, Chat, Message, Analysis


def _make_job(job_id="job-1", kind="follow_up", file_paths=None,
              user_id="user-1", chat_id="chat-1", message_id="msg-1",
              created_at=None):
    job = MagicMock()
    job.id = job_id
    job.kind = kind
    job.status = "queued"
    job.file_paths = file_paths
    job.user_id = user_id
    job.chat_id = chat_id
    job.message_id = message_id
    job.created_at = created_at or datetime(2026, 12, 15, 10, 0, tzinfo=timezone.utc)
    return job


def _mock_db(mock_db, job, chat=None, user_message=None, analysis=None, history=None):
    """Configure db.get and db.execute return values."""

    def _get(cls, ident):
        if cls is Job:
            return job
        if cls is Chat:
            return chat
        if cls is Message:
            return user_message
        return None

    mock_db.get.side_effect = _get

    scalars = MagicMock()
    scalars.first.return_value = analysis
    scalars.all.return_value = history or []
    mock_db.execute.return_value.scalars.return_value = scalars
    mock_db.execute.return_value.rowcount = 1  # the job claim (queued -> running) succeeds

    return mock_db


def test_job_runner_fallback():
    job_id = str(uuid.uuid4())
    JobRunner._jobs[job_id] = type('MockJob', (), {'status': 'queued', 'error_code': None})()
    try:
        with patch("app.features.chat.services.db.get", return_value=None):
            JobRunner.update_job_status(job_id, 'completed')
        assert JobRunner._jobs[job_id].status == 'completed'
    finally:
        JobRunner._jobs.pop(job_id, None)


def test_run_job_follow_up_success():
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())

    job = _make_job(job_id, kind="follow_up", chat_id=chat_id, message_id=message_id)
    chat = MagicMock()
    chat.id = chat_id
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "What does section 5 mean?"
    analysis = MagicMock()
    analysis.data = {"contract_title": "Test", "risk_level": "safe"}

    with patch("app.features.chat.services.db") as mock_db:
        _mock_db(mock_db, job, chat=chat, user_message=user_message,
                 analysis=analysis, history=[user_message])

        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs
            mock_gs.follow_up.return_value = "follow-up answer"

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.follow_up.assert_called_once()
    assert job.status == "completed"


def test_run_job_follow_up_no_analysis():
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())

    job = _make_job(job_id, kind="follow_up", chat_id=chat_id, message_id=message_id)
    chat = MagicMock()
    chat.id = chat_id
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "What does section 5 mean?"

    with patch("app.features.chat.services.db") as mock_db:
        _mock_db(mock_db, job, chat=chat, user_message=user_message, analysis=None, history=[])

        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.follow_up.assert_not_called()
    assert job.status == "failed"
    assert job.error_code == "validation_failed"


def test_run_job_analysis_success():
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())
    file_paths = "/tmp/file1.pdf,/tmp/file2.png"

    job = _make_job(job_id, kind="analysis", file_paths=file_paths, chat_id=chat_id, message_id=message_id)
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "Analyze this contract"

    analysis_result = {
        "schema_version": 1,
        "prompt_version": "analysis-1",
        "contract_title": "Test Contract",
        "contract_type": "employment",
        "contract_language": "en",
        "user_side": None,
        "risk_level": "safe",
        "summary": "test summary",
        "parties": [],
        "party_balance": {"favors": "balanced", "reason": "ok"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "explanation",
    }

    with patch("app.features.chat.services.db") as mock_db:
        chat = MagicMock()
        chat.id = chat_id
        _mock_db(mock_db, job, chat=chat, user_message=user_message)

        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs
            mock_gs.analyze_contract.return_value = analysis_result

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.analyze_contract.assert_called_once_with(["/tmp/file1.pdf", "/tmp/file2.png"], "Analyze this contract")
    assert job.status == "completed"


def test_run_job_analysis_no_files():
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())

    job = _make_job(job_id, kind="analysis", file_paths=None, chat_id=chat_id, message_id=message_id)
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "Analyze this contract"

    analysis_result = {
        "schema_version": 1,
        "prompt_version": "analysis-1",
        "contract_title": "Test Contract",
        "contract_type": "employment",
        "contract_language": "en",
        "user_side": None,
        "risk_level": "safe",
        "summary": "test summary",
        "parties": [],
        "party_balance": {"favors": "balanced", "reason": "ok"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "explanation",
    }

    with patch("app.features.chat.services.db") as mock_db:
        chat = MagicMock()
        chat.id = chat_id
        _mock_db(mock_db, job, chat=chat, user_message=user_message)

        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs
            mock_gs.analyze_contract.return_value = analysis_result

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.analyze_contract.assert_called_once_with([], "Analyze this contract")
    assert job.status == "completed"


def test_run_job_analysis_gemini_fails():
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())

    job = _make_job(job_id, kind="analysis", file_paths="/tmp/file.pdf", chat_id=chat_id, message_id=message_id)
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "Analyze this contract"

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use"):
        chat = MagicMock()
        chat.id = chat_id
        _mock_db(mock_db, job, chat=chat, user_message=user_message)

        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs
            mock_gs.analyze_contract.side_effect = Exception("Gemini error")

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.analyze_contract.assert_called_once_with(["/tmp/file.pdf"], "Analyze this contract")
    assert job.status == "failed"
    assert job.error_code == "ai_failed"


def _analysis_job_and_message(file_paths="/tmp/a.pdf"):
    job = _make_job(str(uuid.uuid4()), kind="analysis", file_paths=file_paths)
    user_message = MagicMock()
    user_message.text = "ctx"
    return job, user_message


def test_run_job_analysis_save_fails_marks_failed_and_cleans_files():
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"risk_level": "safe", "contract_type": "other"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use"), \
         patch("app.features.chat.services.FilesService.cleanup_file") as cleanup:
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        # Commit 1 is the claim; commit 2 (the Analysis row) fails, e.g. a DataError.
        mock_db.commit.side_effect = [None, Exception("DataError"), None]
        JobRunner.run_job(str(job.id), mock_gs)

    mock_db.rollback.assert_called_once()
    assert job.status == "failed"
    assert job.error_code == "internal"
    cleanup.assert_called_once_with("/tmp/a.pdf")


def test_run_job_analysis_missing_prompt_version_saved_as_unknown():
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"prompt_version": None, "risk_level": "safe"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        JobRunner.run_job(str(job.id), mock_gs)

    saved = [c.args[0] for c in mock_db.add.call_args_list if isinstance(c.args[0], Analysis)]
    assert saved[0].prompt_version == "unknown"
    assert job.status == "completed"


def test_notification_failure_keeps_completed_status():
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"prompt_version": "analysis-1"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.FilesService.cleanup_file"), \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user", side_effect=RuntimeError("fcm down")):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "completed"
    mock_db.rollback.assert_not_called()


def test_start_runs_job_in_background_thread_with_app_context(app):
    import threading
    from flask import has_app_context

    ran = threading.Event()
    seen = {}

    def fake_run_job(job_id, gs=None):
        seen["job_id"] = job_id
        seen["thread"] = threading.current_thread().name
        seen["app_context"] = has_app_context()
        ran.set()

    with app.app_context(), patch.object(JobRunner, "run_job", side_effect=fake_run_job):
        JobRunner.start("job-9", None)
        assert ran.wait(5)

    assert seen == {"job_id": "job-9", "thread": "job-job-9", "app_context": True}


def test_run_job_not_claimed_does_nothing():
    """Another runner has the job (or it ended): no Gemini call, no file cleanup."""
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.FilesService.cleanup_file") as cleanup:
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        mock_db.execute.return_value.rowcount = 0
        JobRunner.run_job(str(job.id), mock_gs)

    mock_gs.analyze_contract.assert_not_called()
    cleanup.assert_not_called()


def test_run_job_analysis_saves_assistant_message_linked_to_analysis():
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"prompt_version": "analysis-1"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        mock_db.add.side_effect = lambda obj: setattr(obj, "id", obj.id or uuid.uuid4())
        JobRunner.run_job(str(job.id), mock_gs)

    added = [c.args[0] for c in mock_db.add.call_args_list]
    assistant = next(o for o in added if isinstance(o, Message))
    analysis = next(o for o in added if isinstance(o, Analysis))
    assert (assistant.role, assistant.kind) == ("assistant", "analysis")
    assert analysis.message_id == assistant.id
    assert job.result_message_id == assistant.id


def test_fail_if_stale():
    from datetime import datetime, timedelta, timezone

    now = datetime.now(timezone.utc)
    fresh = _make_job()
    fresh.updated_at = now - timedelta(minutes=1)
    old = _make_job()
    old.status = "running"
    old.updated_at = now - JobRunner.STALE_AFTER - timedelta(seconds=1)
    done = _make_job()
    done.status = "completed"
    done.updated_at = now - timedelta(days=1)

    with patch.object(JobRunner, "update_job_status") as update_status:
        assert JobRunner.fail_if_stale(fresh) is False
        assert JobRunner.fail_if_stale(done) is False
        assert JobRunner.fail_if_stale(old) is True
    update_status.assert_called_once_with(str(old.id), "failed", "internal")


def test_failed_analysis_refunds_scan_once():
    job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-42",
                    created_at=datetime(2026, 12, 18, 9, 0, tzinfo=timezone.utc))
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        JobRunner.update_job_status(str(job.id), "failed", "ai_failed")

    refund.assert_called_once_with("user-42", "scan", "2026-12")
    assert job.status == "failed"
    assert job.error_code == "ai_failed"
    mock_db.commit.assert_called_once()


def test_completed_analysis_does_not_refund():
    job = _make_job(str(uuid.uuid4()), kind="analysis")
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        JobRunner.update_job_status(str(job.id), "completed")

    refund.assert_not_called()
    assert job.status == "completed"


def test_failing_already_ended_job_does_not_refund_or_notify():
    job = _make_job(str(uuid.uuid4()), kind="analysis")
    job.status = "failed"
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification") as add_notif, \
         patch("app.features.chat.services.send_to_user") as send:
        _mock_db(mock_db, job)
        mock_db.execute.return_value.rowcount = 0
        JobRunner.update_job_status(str(job.id), "failed", "internal")

    refund.assert_not_called()
    add_notif.assert_not_called()
    send.assert_not_called()


def test_failed_follow_up_does_not_refund():
    job = _make_job(str(uuid.uuid4()), kind="follow_up")
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        JobRunner.update_job_status(str(job.id), "failed", "ai_failed")

    refund.assert_not_called()
    assert job.status == "failed"


def test_fail_if_stale_analysis_refunds_once():
    job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-7",
                    created_at=datetime(2026, 11, 30, 23, 55, tzinfo=timezone.utc))
    job.status = "running"
    job.updated_at = datetime.now(timezone.utc) - JobRunner.STALE_AFTER - timedelta(seconds=1)
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        assert JobRunner.fail_if_stale(job) is True

    refund.assert_called_once_with("user-7", "scan", "2026-11")
    assert job.status == "failed"
    assert job.error_code == "internal"


def test_failed_analysis_refunds_created_month_not_current():
    # Naive timestamp should also be treated as UTC.
    job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-9",
                    created_at=datetime(2026, 1, 31, 23, 59))
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        JobRunner.update_job_status(str(job.id), "failed", "internal")

    refund.assert_called_once_with("user-9", "scan", "2026-01")


def test_failed_analysis_refund_runs_before_commit_in_same_transaction():
    order = []
    job = _make_job(str(uuid.uuid4()), kind="analysis")
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use", side_effect=lambda *a: order.append("refund")), \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job)
        mock_db.execute.side_effect = lambda stmt: (order.append("update"), MagicMock(rowcount=1))[1]
        mock_db.commit.side_effect = lambda: order.append("commit")
        JobRunner.update_job_status(str(job.id), "failed", "ai_failed")

    assert order == ["update", "refund", "commit"]


def test_completed_job_sends_notification_en_and_fallback():
    job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-1", chat_id="chat-9")
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="notif-1") as add_notif, \
         patch("app.features.chat.services.send_to_user") as send:
        _mock_db(mock_db, job)  # db.get(User, ...) returns None -> fallback to "en"
        JobRunner.update_job_status(str(job.id), "completed")

    add_notif.assert_called_once_with("user-1", "analysis_done", "chat-9")
    send.assert_called_once()
    args, kwargs = send.call_args
    assert args == ("user-1", {"type": "analysis_done", "chat_id": "chat-9", "notification_id": "notif-1"})
    assert kwargs["notification"]["title"] == "Analysis complete"
    assert kwargs["notification"]["body"]


def test_completed_job_sends_notification_ar():
    from app.features.me.models import User

    job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-ar", chat_id="chat-7")
    user = MagicMock(locale="ar")
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="notif-ar") as add_notif, \
         patch("app.features.chat.services.send_to_user") as send:
        _mock_db(mock_db, job)
        base_get = mock_db.get.side_effect
        mock_db.get.side_effect = lambda cls, ident: user if cls is User else base_get(cls, ident)
        JobRunner.update_job_status(str(job.id), "completed")

    add_notif.assert_called_once_with("user-ar", "analysis_done", "chat-7")
    _, kwargs = send.call_args
    assert kwargs["notification"]["title"] == "اكتمل التحليل"
    assert kwargs["notification"]["body"]


def test_failed_job_sends_notification_en_and_ar():
    from app.features.me.models import User

    for locale, expected_title in (("en", "Analysis failed"), ("ar", "فشل التحليل")):
        job = _make_job(str(uuid.uuid4()), kind="analysis", user_id="user-1", chat_id="chat-3")
        user = MagicMock(locale=locale)
        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.refund_use"), \
             patch("app.features.chat.services.add_notification", return_value="notif-f") as add_notif, \
             patch("app.features.chat.services.send_to_user") as send:
            _mock_db(mock_db, job)
            base_get = mock_db.get.side_effect
            mock_db.get.side_effect = lambda cls, ident: user if cls is User else base_get(cls, ident)
            JobRunner.update_job_status(str(job.id), "failed", "ai_failed")

        add_notif.assert_called_once_with("user-1", "analysis_failed", "chat-3")
        args, kwargs = send.call_args
        assert args == ("user-1", {"type": "analysis_failed", "chat_id": "chat-3", "notification_id": "notif-f"})
        assert kwargs["notification"]["title"] == expected_title
        assert kwargs["notification"]["body"]


def test_notification_service_forwards_to_fcm():
    from app.features.chat.services import notification_service

    with patch("app.features.notifications.services.fcm.add_notification", return_value="real-id") as real_add, \
         patch("app.features.notifications.services.fcm.send_to_user") as real_send:
        nid = notification_service.add_notification("u1", "analysis_done", "c1")
        notification_service.send_to_user("u1", {"chat_id": "c1"}, {"title": "t", "body": "b"})

    assert nid == "real-id"
    real_add.assert_called_once_with("u1", "analysis_done", "c1", None)
    real_send.assert_called_once_with("u1", {"chat_id": "c1"}, {"title": "t", "body": "b"})


def _make_api_error(code: int, message: str = "SECRET_ERR_BODY"):
    import httpx
    from google.genai import errors as genai_errors

    cls = genai_errors.ClientError if 400 <= code < 500 else genai_errors.ServerError
    return cls(code, httpx.Response(code, json={"error": {"message": message, "status": "ERR"}}))


def test_run_analysis_429_sets_rate_limited_and_logs_safely(caplog):
    import logging

    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.side_effect = _make_api_error(429, "SENSITIVE_CONTRACT_MARKER")

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"), \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        with caplog.at_level(logging.ERROR):
            JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "rate_limited"
    refund.assert_called_once()
    assert str(job.id) in caplog.text
    assert "ClientError" in caplog.text
    assert "429" in caplog.text
    assert "SENSITIVE_CONTRACT_MARKER" not in caplog.text


def test_run_follow_up_429_sets_rate_limited_and_logs_safely(caplog):
    import logging

    job = _make_job(str(uuid.uuid4()), kind="follow_up")
    user_message = MagicMock(text="SENSITIVE_USER_Q", created_at=datetime(2026, 12, 15, 10, 0, tzinfo=timezone.utc))
    analysis = MagicMock(data={"contract_title": "Test", "risk_level": "safe"})
    mock_gs = MagicMock()
    mock_gs.follow_up.side_effect = _make_api_error(429, "SENSITIVE_QUOTA_MARKER")

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message, analysis=analysis)
        with caplog.at_level(logging.ERROR):
            JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "rate_limited"
    assert str(job.id) in caplog.text
    assert "ClientError" in caplog.text
    assert "429" in caplog.text
    assert "SENSITIVE_QUOTA_MARKER" not in caplog.text
    assert "SENSITIVE_USER_Q" not in caplog.text


def _daily_quota_error():
    import httpx
    from google.genai import errors as genai_errors

    body = {"error": {"code": 429, "message": "SENSITIVE_QUOTA_MARKER", "status": "RESOURCE_EXHAUSTED",
                      "details": [{"@type": "type.googleapis.com/google.rpc.QuotaFailure",
                                   "violations": [{"quotaId": "GenerateRequestsPerDayPerProjectPerModel-FreeTier"}]}]}}
    return genai_errors.ClientError(429, httpx.Response(429, json=body))


def test_run_analysis_daily_quota_sets_quota_exhausted_and_refunds():
    job, user_message = _analysis_job_and_message()
    mock_gs = MagicMock()
    mock_gs.analyze_contract.side_effect = _daily_quota_error()

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.refund_use") as refund, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"), \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message)
        JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "quota_exhausted"
    refund.assert_called_once()


def test_run_follow_up_daily_quota_sets_quota_exhausted():
    job = _make_job(str(uuid.uuid4()), kind="follow_up")
    user_message = MagicMock(text="q", created_at=datetime(2026, 12, 15, 10, 0, tzinfo=timezone.utc))
    analysis = MagicMock(data={"contract_title": "Test", "risk_level": "safe"})
    mock_gs = MagicMock()
    mock_gs.follow_up.side_effect = _daily_quota_error()

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message, analysis=analysis)
        JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "quota_exhausted"


def test_run_follow_up_empty_response_does_not_save_message():
    job = _make_job(str(uuid.uuid4()), kind="follow_up")
    user_message = MagicMock(text="q", created_at=datetime(2026, 12, 15, 10, 0, tzinfo=timezone.utc))
    analysis = MagicMock(data={"contract_title": "Test", "risk_level": "safe"})
    mock_gs = MagicMock()
    mock_gs.follow_up.side_effect = ValueError("Empty response")

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message, analysis=analysis)
        JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "ai_failed"
    mock_db.add.assert_not_called()


def test_run_follow_up_503_marks_ai_failed_and_logs_safely(caplog):
    import logging

    job = _make_job(str(uuid.uuid4()), kind="follow_up")
    user_message = MagicMock(text="SECRET_Q", created_at=datetime(2026, 12, 15, 10, 0, tzinfo=timezone.utc))
    analysis = MagicMock(data={"contract_title": "Test", "risk_level": "safe"})
    mock_gs = MagicMock()
    mock_gs.follow_up.side_effect = _make_api_error(503, "SECRET_503_BODY")

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"):
        _mock_db(mock_db, job, chat=MagicMock(), user_message=user_message, analysis=analysis)
        with caplog.at_level(logging.ERROR):
            JobRunner.run_job(str(job.id), mock_gs)

    assert job.status == "failed"
    assert job.error_code == "ai_failed"
    assert str(job.id) in caplog.text
    assert "ServerError" in caplog.text
    assert "503" in caplog.text
    assert "SECRET_503_BODY" not in caplog.text
    assert "SECRET_Q" not in caplog.text


def test_run_analysis_sets_and_replaces_chat_title():
    for initial_title in (None, "New Chat"):
        job, user_message = _analysis_job_and_message()
        chat = MagicMock(title=initial_title)
        mock_gs = MagicMock()
        mock_gs.analyze_contract.return_value = {"contract_title": "  Rental Agreement  ", "prompt_version": "analysis-1"}

        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.add_notification", return_value="n1"), \
             patch("app.features.chat.services.send_to_user"), \
             patch("app.features.chat.services.FilesService.cleanup_file"):
            _mock_db(mock_db, job, chat=chat, user_message=user_message)
            JobRunner.run_job(str(job.id), mock_gs)

        assert chat.title == "Rental Agreement"


def test_run_analysis_truncates_long_chat_title():
    job, user_message = _analysis_job_and_message()
    chat = MagicMock(title=None)
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"contract_title": "A" * 350, "prompt_version": "analysis-1"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"), \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=chat, user_message=user_message)
        JobRunner.run_job(str(job.id), mock_gs)

    assert chat.title == "A" * 300


def test_run_analysis_ignores_blank_or_non_string_title():
    for bad_title in ("", "   ", None, 123):
        job, user_message = _analysis_job_and_message()
        chat = MagicMock(title="Existing Title")
        mock_gs = MagicMock()
        mock_gs.analyze_contract.return_value = {"contract_title": bad_title, "prompt_version": "analysis-1"}

        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.add_notification", return_value="n1"), \
             patch("app.features.chat.services.send_to_user"), \
             patch("app.features.chat.services.FilesService.cleanup_file"):
            _mock_db(mock_db, job, chat=chat, user_message=user_message)
            JobRunner.run_job(str(job.id), mock_gs)

        assert chat.title == "Existing Title"


def test_run_analysis_failure_leaves_chat_title_unchanged():
    for initial_title in (None, "Existing Title"):
        job, user_message = _analysis_job_and_message()
        chat = MagicMock(title=initial_title)
        mock_gs = MagicMock()
        mock_gs.analyze_contract.side_effect = RuntimeError("boom")

        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.refund_use"), \
             patch("app.features.chat.services.add_notification", return_value="n1"), \
             patch("app.features.chat.services.send_to_user"), \
             patch("app.features.chat.services.FilesService.cleanup_file"):
            _mock_db(mock_db, job, chat=chat, user_message=user_message)
            JobRunner.run_job(str(job.id), mock_gs)

        assert chat.title == initial_title


def test_run_analysis_later_analysis_updates_chat_title():
    job, user_message = _analysis_job_and_message()
    chat = MagicMock(title="First Contract")
    mock_gs = MagicMock()
    mock_gs.analyze_contract.return_value = {"contract_title": "Amended Contract", "prompt_version": "analysis-1"}

    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="n1"), \
         patch("app.features.chat.services.send_to_user"), \
         patch("app.features.chat.services.FilesService.cleanup_file"):
        _mock_db(mock_db, job, chat=chat, user_message=user_message)
        JobRunner.run_job(str(job.id), mock_gs)

    assert chat.title == "Amended Contract"


def test_run_job_follow_up_trims_history_and_drops_duplicate():
    """History is trimmed to FOLLOW_UP_HISTORY_LIMIT and the current user message is dropped
    (it is passed separately to gemini_service.follow_up)."""
    job_id = str(uuid.uuid4())
    chat_id = str(uuid.uuid4())
    message_id = str(uuid.uuid4())
    job = _make_job(job_id, kind="follow_up", chat_id=chat_id, message_id=message_id)
    chat = MagicMock()
    chat.id = chat_id
    user_message = MagicMock()
    user_message.id = message_id
    user_message.text = "What does section 5 mean?"
    analysis = MagicMock()
    analysis.data = {"contract_title": "Test", "risk_level": "safe"}

    older_user = MagicMock()
    older_user.id = "older-user"
    older_user.role = "user"
    older_user.text = "First question"
    older_assistant = MagicMock()
    older_assistant.id = "older-assistant"
    older_assistant.role = "assistant"
    older_assistant.text = "First answer"

    # newest first, as SQL order_by(created_at.desc()) returns
    history = [user_message, older_assistant, older_user]

    with patch("app.features.chat.services.db") as mock_db:
        _mock_db(mock_db, job, chat=chat, user_message=user_message,
                 analysis=analysis, history=history)
        with patch("app.features.chat.services.GeminiService") as mock_gs_cls:
            mock_gs = MagicMock()
            mock_gs_cls.return_value = mock_gs
            mock_gs.follow_up.return_value = "follow-up answer"

            JobRunner.run_job(job_id, mock_gs)

    mock_gs.follow_up.assert_called_once()
    # follow_up(analysis, chat_history, user_message) -> chat_history is arg 2.
    chat_history = mock_gs.follow_up.call_args.args[1]
    assert chat_history == [
        {"role": "user", "content": "First question"},
        {"role": "assistant", "content": "First answer"},
    ]


def test_purge_terminal_jobs_ttl():
    """Terminal jobs older than _JOBS_TTL are dropped from _jobs; recent terminal and
    non-terminal jobs are kept."""
    now = datetime.now(timezone.utc)
    old_terminal = MagicMock(status="completed", updated_at=now - timedelta(days=2))
    recent_terminal = MagicMock(status="failed", updated_at=now)
    non_terminal = MagicMock(status="queued", updated_at=now - timedelta(days=2))

    original = dict(JobRunner._jobs)
    JobRunner._jobs = {"old": old_terminal, "recent": recent_terminal, "nonterm": non_terminal}
    try:
        JobRunner._purge_terminal_jobs()
        assert "old" not in JobRunner._jobs
        assert "recent" in JobRunner._jobs
        assert "nonterm" in JobRunner._jobs
    finally:
        JobRunner._jobs = original


def test_purge_terminal_jobs_skips_mock_jobs():
    """Purging must not crash when _jobs holds mock jobs without a real datetime updated_at."""
    original = dict(JobRunner._jobs)
    JobRunner._jobs = {"mock": MagicMock(status="failed")}
    try:
        JobRunner._purge_terminal_jobs()
        assert "mock" in JobRunner._jobs
    finally:
        JobRunner._jobs = original


def test_follow_up_job_does_not_notify():
    for status in ("completed", "failed"):
        job = _make_job(str(uuid.uuid4()), kind="follow_up", user_id="user-1", chat_id="chat-1")
        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.add_notification") as add_notif, \
             patch("app.features.chat.services.send_to_user") as send:
            _mock_db(mock_db, job)
            JobRunner.update_job_status(str(job.id), status, "ai_failed" if status == "failed" else None)

        add_notif.assert_not_called()
        send.assert_not_called()


def test_analysis_job_with_active_subscriber_skips_notification():
    job_id = str(uuid.uuid4())
    job = _make_job(job_id, kind="analysis", user_id="user-1", chat_id="chat-1")
    JobRunner.add_subscriber(job_id)
    try:
        with patch("app.features.chat.services.db") as mock_db, \
             patch("app.features.chat.services.add_notification") as add_notif, \
             patch("app.features.chat.services.send_to_user") as send:
            _mock_db(mock_db, job)
            JobRunner.update_job_status(job_id, "completed")

        add_notif.assert_not_called()
        send.assert_not_called()
    finally:
        JobRunner.remove_subscriber(job_id)


def test_analysis_job_notifies_after_subscriber_removed():
    job_id = str(uuid.uuid4())
    job = _make_job(job_id, kind="analysis", user_id="user-1", chat_id="chat-1")
    JobRunner.add_subscriber(job_id)
    JobRunner.remove_subscriber(job_id)
    with patch("app.features.chat.services.db") as mock_db, \
         patch("app.features.chat.services.add_notification", return_value="notif-1") as add_notif, \
         patch("app.features.chat.services.send_to_user") as send:
        _mock_db(mock_db, job)
        JobRunner.update_job_status(job_id, "completed")

    add_notif.assert_called_once_with("user-1", "analysis_done", "chat-1")
    send.assert_called_once()
