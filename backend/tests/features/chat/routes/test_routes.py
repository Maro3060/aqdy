import io
import pytest
import uuid
from datetime import datetime
from unittest.mock import patch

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


def test_create_chat_success(client, mock_session, mock_files_service):
    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add

    data = {
        "text": "Please analyze this contract",
        "files": (io.BytesIO(b"%PDF-1.4 test contract content"), "contract.pdf")
    }

    response = client.post("/v1/chats", data=data, content_type="multipart/form-data")
    assert response.status_code == 202
    json_data = response.get_json()
    assert "chat_id" in json_data
    assert "message_id" in json_data
    assert "job_id" in json_data
    assert json_data["kind"] == "analysis"

    assert mock_files_service.validate_and_save_file.called
    assert mock_session.commit.called


def test_create_chat_no_files(client):
    data = {
        "text": "Hello without files"
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data")
    assert response.status_code == 400
    assert response.get_json()["code"] == "validation_failed"


def test_post_message_follow_up(client, mock_session, mock_gemini_service, mock_files_service):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="test-user", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="What does section 5 mean?", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="test-user", chat_id=chat_id, message_id=message_id, kind="follow_up")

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
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data")

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    assert json_data["chat_id"] == str(chat_id)
    assert mock_session.commit.called
    mock_gemini_service.follow_up.assert_called_once()


def test_post_message_follow_up_no_analysis(client, mock_session, mock_gemini_service):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="test-user", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text="What does section 5 mean?", created_at=datetime(2026, 12, 18, 10, 0, 0))
    mock_job = Job(id=job_id, user_id="test-user", chat_id=chat_id, message_id=message_id, kind="follow_up")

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
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data")

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    # follow_up ran but failed (no analysis): job marked failed, no assistant message saved.
    mock_gemini_service.follow_up.assert_not_called()


def test_post_message_analysis(client, mock_session, mock_files_service):
    chat_id = uuid.uuid4()
    message_id = uuid.uuid4()
    job_id = uuid.uuid4()

    mock_chat = Chat(id=chat_id, user_id="test-user", title="Test Chat")
    mock_user_message = Message(id=message_id, chat_id=chat_id, role="user", text=None)
    mock_job = Job(id=job_id, user_id="test-user", chat_id=chat_id, message_id=message_id, kind="analysis")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    _mock_get(mock_session, mock_job, mock_chat, mock_user_message)

    data = {
        "text": "Please analyze",
        "files": (io.BytesIO(b"%PDF-1.4 test"), "contract.pdf")
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data")

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "analysis"
    # analysis kind is not executed inline (run_job only handles follow_up).
    mock_files_service.validate_and_save_file.called


def test_sse_follow_up_streams_answer(client, mock_session, mock_gemini_service):
    chat_id = uuid.uuid4()
    job_id = uuid.uuid4()
    assistant_id = uuid.uuid4()

    mock_job = Job(id=job_id, user_id="test-user", chat_id=chat_id, message_id=job_id, kind="follow_up")
    mock_job.status = "completed"

    mock_assistant = Message(id=assistant_id, chat_id=chat_id, role="assistant", kind="follow_up", text="part one part two")

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add
    # db.get(Job, ...) -> completed follow-up job
    mock_session.get.side_effect = lambda cls, ident: mock_job if cls is Job else None
    # db.execute(...).scalars().first() -> assistant message for SSE replay
    mock_session.execute.return_value.scalars.return_value.first.return_value = mock_assistant

    response = client.get(f"/v1/jobs/{job_id}/events")
    assert response.status_code == 200
    body = response.get_data(as_text=True)
    assert "event: answer" in body
    assert "part one" in body
    assert "event: done" in body
    assert str(assistant_id) in body
