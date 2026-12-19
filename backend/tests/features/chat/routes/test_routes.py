import io
import pytest
import uuid
from datetime import datetime
from unittest.mock import MagicMock, patch

from firebase_admin import auth as fb_auth

from app.features.chat.models import Chat, Message, Job, Analysis


@pytest.fixture(autouse=True)
def mock_gemini_service():
    with patch("app.features.chat.routes.gemini_service") as mock:
        yield mock


@pytest.fixture
def mock_session():
    with patch("app.features.chat.routes.session") as mock:
        with patch("app.features.chat.services.db", mock):
            yield mock


@pytest.fixture
def mock_files_service():
    with patch("app.features.chat.routes.FilesService") as mock:
        mock.validate_and_save_file.return_value = "/tmp/fake_path"
        yield mock


def _mock_get(mock_session, job, chat, user_message):
    """db.get returns a different object depending on the model class."""

    def _get(cls, ident):
        if cls is Job:
            return job
        if cls is Chat:
            return chat
        if cls is Message:
            return user_message
        return None

    mock_session.get.side_effect = _get


def _mock_execute(mock_session, analysis, history, assistant=None):
    """db.execute(...).scalars().first() -> analysis; .all() -> history."""
    scalars = mock_session.execute.return_value.scalars
    scalars.return_value.first.return_value = analysis
    scalars.return_value.all.return_value = history or []
    return scalars


def test_create_chat_success(client, mock_session, mock_files_service, mock_gemini_service, fake_firebase, auth_header):
    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    mock_gemini_service.analyze_contract.return_value = {
        "schema_version": 1,
        "prompt_version": "v1",
        "contract_title": "Test Contract",
        "contract_type": "employment",
        "contract_language": "en",
        "user_side": "employee",
        "risk_level": "caution",
        "summary": "A test contract.",
        "parties": [],
        "party_balance": {"favors": "balanced", "reason": "even"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "Explanation.",
    }

    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()
    analysis_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="New Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="Please analyze this contract", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=message_id, kind="analysis", file_paths="/tmp/fake_path")
    mock_analysis = Analysis(id=analysis_id, chat_id=chat_id, message_id=message_id, schema_version="1", prompt_version="v1", data={}, risk_level="caution", contract_type="employment")

    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)
    mock_session.execute.return_value.scalars.return_value.first.return_value = mock_analysis

    data = {
        "text": "Please analyze this contract",
        "files": (io.BytesIO(b"%PDF-1.4 test contract content"), "contract.pdf")
    }

    response = client.post("/v1/chats", data=data, content_type="multipart/form-data",
                           headers=auth_header)
    assert response.status_code == 202
    json_data = response.get_json()
    assert "chat_id" in json_data
    assert "message_id" in json_data
    assert "job_id" in json_data
    assert json_data["kind"] == "analysis"

    assert mock_files_service.validate_and_save_file.called
    assert mock_session.commit.called
    mock_gemini_service.analyze_contract.assert_called_once()


def test_create_chat_analysis_ai_failed(client, mock_session, mock_files_service, mock_gemini_service, fake_firebase, auth_header):
    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    mock_gemini_service.analyze_contract.side_effect = Exception("AI down")

    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="New Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="Please analyze this contract", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=message_id, kind="analysis", file_paths="/tmp/fake_path")

    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)

    data = {
        "text": "Please analyze this contract",
        "files": (io.BytesIO(b"%PDF-1.4 test contract content"), "contract.pdf")
    }

    response = client.post("/v1/chats", data=data, content_type="multipart/form-data",
                           headers=auth_header)
    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "analysis"
    # AI failure marks the job failed instead of leaving it queued.
    assert mock_job.status == "failed"
    assert mock_job.error_code == "ai_failed"


def test_create_chat_no_token_401(client, fake_firebase):
    data = {
        "text": "Please analyze this contract",
        "files": (io.BytesIO(b"%PDF-1.4 test contract content"), "contract.pdf")
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_create_chat_bad_token_401(client, fake_firebase):
    fake_firebase.raise_next(fb_auth.InvalidIdTokenError("bad token"))
    headers = {"Authorization": "Bearer bad-token"}
    data = {
        "text": "Please analyze this contract",
        "files": (io.BytesIO(b"%PDF-1.4 test contract content"), "contract.pdf")
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data",
                           headers=headers)
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_create_chat_no_files(client, fake_firebase, auth_header):
    data = {
        "text": "Hello without files"
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data",
                           headers=auth_header)
    assert response.status_code == 400
    assert response.get_json()["code"] == "validation_failed"


def test_post_message_no_token_401(client, fake_firebase):
    chat_id = uuid.uuid4()
    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data,
                           content_type="multipart/form-data")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_post_message_bad_token_401(client, fake_firebase):
    fake_firebase.raise_next(fb_auth.InvalidIdTokenError("bad token"))
    chat_id = uuid.uuid4()
    headers = {"Authorization": "Bearer bad-token"}
    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data,
                           content_type="multipart/form-data", headers=headers)
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_post_message_follow_up(client, mock_session, mock_gemini_service, mock_files_service, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="What does section 5 mean?", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=message_id, kind="follow_up")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)
    mock_analysis = type("Analysis", (), {"data": {"schema_version": 1, "contract_title": "test"}})()
    _mock_execute(mock_session, mock_analysis, [mock_user_message])
    mock_gemini_service.follow_up.return_value = "markdown answer"

    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data",
                           headers=auth_header)

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    assert json_data["chat_id"] == str(chat_id)
    assert mock_session.commit.called
    mock_gemini_service.follow_up.assert_called_once()


def test_post_message_follow_up_no_analysis(client, mock_session, mock_gemini_service, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="What does section 5 mean?", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=message_id, kind="follow_up")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)
    # No analysis stored: scalars().first() returns None.
    mock_session.execute.return_value.scalars.return_value.first.return_value = None
    mock_session.execute.return_value.scalars.return_value.all.return_value = []

    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data",
                           headers=auth_header)

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    # follow_up ran but failed (no analysis): job marked failed, no assistant message saved.
    mock_gemini_service.follow_up.assert_not_called()


def test_post_message_analysis(client, mock_session, mock_files_service, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text=None)
    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=message_id, kind="analysis")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)

    data = {
        "text": "Please analyze",
        "files": (io.BytesIO(b"%PDF-1.4 test"), "contract.pdf")
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data",
                           headers=auth_header)

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "analysis"
    # analysis kind is not executed inline (run_job only handles follow_up).
    mock_files_service.validate_and_save_file.called


def test_stream_job_events_no_token_401(client, fake_firebase):
    job_id = uuid.uuid4()
    response = client.get(f"/v1/jobs/{job_id}/events")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_stream_job_events_unknown_job_404(client, mock_session, fake_firebase, auth_header):
    job_id = uuid.uuid4()
    mock_session.get.side_effect = lambda cls, ident: None
    response = client.get(f"/v1/jobs/{job_id}/events", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_stream_job_events_other_user_job_404(client, mock_session, fake_firebase, auth_header):
    job_id = uuid.uuid4()
    mock_job = Job(id=job_id, user_id="user-2", chat_id=uuid.uuid4(), message_id=uuid.uuid4(), kind="analysis")
    mock_session.get.side_effect = lambda cls, ident: mock_job if cls is Job else None
    response = client.get(f"/v1/jobs/{job_id}/events", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_stream_job_events_own_job_200(client, mock_session, mock_gemini_service, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    job_id = uuid.uuid4()
    assistant_id = uuid.uuid4()

    mock_job = Job(id=job_id, user_id="user-1", chat_id=chat_id, message_id=job_id, kind="follow_up")
    mock_job.status = "completed"

    mock_assistant = Message(id=assistant_id, chat_id=chat_id, role="assistant", kind="follow_up", text="part one part two")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    mock_session.get.side_effect = lambda cls, ident: mock_job if cls is Job else None
    mock_session.execute.return_value.scalars.return_value.first.return_value = mock_assistant

    response = client.get(f"/v1/jobs/{job_id}/events", headers=auth_header)
    assert response.status_code == 200
    body = response.get_data(as_text=True)
    assert "event: answer" in body
    assert "part one" in body
    assert "event: done" in body
    assert str(assistant_id) in body


def test_get_chat_own_200(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    user_message_id = uuid.uuid4()
    analysis_message_id = uuid.uuid4()
    analysis_id = uuid.uuid4()

    mock_chat = Chat(
        id=chat_id, user_id="user-1", title="New Chat",
        created_at=datetime(2026, 12, 18, 9, 0, 0),
    )
    m_user = Message(
        id=user_message_id, chat_id=chat_id, role="user",
        text="Analyze this", file_count=1,
        created_at=datetime(2026, 12, 18, 9, 1, 0), kind=None,
    )
    m_analysis = Message(
        id=analysis_message_id, chat_id=chat_id, role="assistant",
        kind="analysis", text=None, file_count=0,
        created_at=datetime(2026, 12, 18, 9, 2, 0),
    )

    def mock_get(cls, ident):
        if cls is Chat:
            return mock_chat
        return None

    mock_session.get.side_effect = mock_get

    msg_scalars = MagicMock()
    msg_scalars.all.return_value = [m_user, m_analysis]
    msg_result = MagicMock()
    msg_result.scalars.return_value = msg_scalars

    analysis_result = MagicMock()
    analysis_result.all.return_value = [(analysis_message_id, analysis_id)]

    job_scalars = MagicMock()
    job_scalars.first.return_value = None
    job_result = MagicMock()
    job_result.scalars.return_value = job_scalars

    mock_session.execute.side_effect = [msg_result, analysis_result, job_result]

    response = client.get(f"/v1/chats/{chat_id}", headers=auth_header)
    assert response.status_code == 200
    data = response.get_json()
    assert data["chat_id"] == str(chat_id)
    assert data["title"] == "New Chat"
    assert data["pending_job_id"] is None
    assert len(data["messages"]) == 2
    assert data["messages"][0]["role"] == "user"
    assert data["messages"][0]["text"] == "Analyze this"
    assert data["messages"][0]["file_count"] == 1
    assert "kind" not in data["messages"][0]
    assert data["messages"][1]["role"] == "assistant"
    assert data["messages"][1]["kind"] == "analysis"
    assert data["messages"][1]["analysis_id"] == str(analysis_id)


def test_get_chat_pending_job(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="user-1", title="Chat",
                     created_at=datetime(2026, 12, 18, 9, 0, 0))
    pending_job = Job(id=job_id, user_id="user-1", chat_id=chat_id,
                      message_id=uuid.uuid4(), kind="analysis", status="queued")

    def mock_get(cls, ident):
        if cls is Chat:
            return mock_chat
        return None

    mock_session.get.side_effect = mock_get

    empty_scalars = MagicMock()
    empty_scalars.all.return_value = []
    empty_result = MagicMock()
    empty_result.scalars.return_value = empty_scalars
    empty_result.all.return_value = []

    job_scalars = MagicMock()
    job_scalars.first.return_value = pending_job
    job_result = MagicMock()
    job_result.scalars.return_value = job_scalars

    mock_session.execute.side_effect = [empty_result, empty_result, job_result]

    response = client.get(f"/v1/chats/{chat_id}", headers=auth_header)
    assert response.status_code == 200
    data = response.get_json()
    assert data["pending_job_id"] == str(job_id)


def test_get_chat_missing_404(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    mock_session.get.side_effect = lambda cls, ident: None
    response = client.get(f"/v1/chats/{chat_id}", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_get_chat_other_user_404(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    mock_chat = Chat(id=chat_id, user_id="user-2", title="Other")
    mock_session.get.side_effect = lambda cls, ident: mock_chat if cls is Chat else None
    response = client.get(f"/v1/chats/{chat_id}", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_get_chat_no_token_401(client, fake_firebase):
    response = client.get(f"/v1/chats/{uuid.uuid4()}")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_get_analysis_own_200(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    analysis_id = uuid.uuid4()

    mock_analysis = Analysis(
        id=analysis_id, chat_id=chat_id, message_id=uuid.uuid4(),
        schema_version="1", prompt_version="v1",
        data={"risk_level": "caution", "contract_title": "T"},
        risk_level="caution", contract_type="employment",
        created_at=datetime(2026, 12, 18, 9, 0, 0),
    )
    mock_chat = Chat(id=chat_id, user_id="user-1", title="Chat")

    def mock_get(cls, ident):
        if cls is Analysis:
            return mock_analysis
        if cls is Chat:
            return mock_chat
        return None

    mock_session.get.side_effect = mock_get

    response = client.get(f"/v1/analyses/{analysis_id}", headers=auth_header)
    assert response.status_code == 200
    data = response.get_json()
    assert data["analysis_id"] == str(analysis_id)
    assert data["chat_id"] == str(chat_id)
    assert data["schema_version"] == "1"
    assert data["prompt_version"] == "v1"
    assert data["data"] == {"risk_level": "caution", "contract_title": "T"}
    assert data["risk_level"] == "caution"
    assert data["contract_type"] == "employment"


def test_get_analysis_missing_404(client, mock_session, fake_firebase, auth_header):
    analysis_id = uuid.uuid4()
    mock_session.get.side_effect = lambda cls, ident: None
    response = client.get(f"/v1/analyses/{analysis_id}", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_get_analysis_other_user_404(client, mock_session, fake_firebase, auth_header):
    analysis_id = uuid.uuid4()
    mock_analysis = Analysis(
        id=analysis_id, chat_id=uuid.uuid4(), message_id=uuid.uuid4(),
        schema_version="1", prompt_version="v1", data={},
        risk_level="safe", contract_type="rental",
    )
    mock_chat = Chat(id=mock_analysis.chat_id, user_id="user-2", title="Other")

    def mock_get(cls, ident):
        if cls is Analysis:
            return mock_analysis
        if cls is Chat:
            return mock_chat
        return None

    mock_session.get.side_effect = mock_get
    response = client.get(f"/v1/analyses/{analysis_id}", headers=auth_header)
    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_get_analysis_no_token_401(client, fake_firebase):
    response = client.get(f"/v1/analyses/{uuid.uuid4()}")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"
