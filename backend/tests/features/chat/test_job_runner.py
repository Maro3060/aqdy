import uuid
from unittest.mock import patch, MagicMock

from app.features.chat.services import JobRunner
from app.features.chat.models import Job, Chat, Message, Analysis


def _make_job(job_id="job-1", kind="follow_up", file_paths=None,
              user_id="user-1", chat_id="chat-1", message_id="msg-1"):
    job = MagicMock()
    job.id = job_id
    job.kind = kind
    job.status = "queued"
    job.file_paths = file_paths
    job.user_id = user_id
    job.chat_id = chat_id
    job.message_id = message_id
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
    assert job.error_code == "no_analysis"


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

    with patch("app.features.chat.services.db") as mock_db:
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
