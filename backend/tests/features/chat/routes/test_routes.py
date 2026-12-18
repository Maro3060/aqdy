import io
import pytest
import uuid
from unittest.mock import patch

from app.features.chat.models import Chat, Message, Job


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


def test_create_chat_success(client, mock_session, mock_files_service, mock_gemini_service):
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
    # Analysis job is queued, not executed inline by the route.
    mock_gemini_service.analyze_contract.assert_not_called()


def test_create_chat_no_files(client, mock_gemini_service):
    data = {
        "text": "Hello without files"
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data")
    assert response.status_code == 400
    assert response.get_json()["code"] == "validation_failed"


def test_post_message_follow_up(client, mock_session, mock_gemini_service):
    chat_id = uuid.uuid4()
    mock_chat = Chat(id=chat_id, user_id="test-user", title="Test Chat")
    mock_session.get.return_value = mock_chat

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()
    mock_session.add.side_effect = mock_add

    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data")

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    assert json_data["chat_id"] == str(chat_id)
    assert mock_session.commit.called
    # Follow-up job is queued, not executed inline by the route.
    mock_gemini_service.follow_up.assert_not_called()


def test_post_message_analysis(client, mock_session, mock_files_service, mock_gemini_service):
    chat_id = uuid.uuid4()
    mock_chat = Chat(id=chat_id, user_id="test-user", title="Test Chat")
    mock_session.get.return_value = mock_chat

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()
    mock_session.add.side_effect = mock_add

    data = {
        "text": "Please analyze",
        "files": (io.BytesIO(b"%PDF-1.4 test"), "contract.pdf")
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data, content_type="multipart/form-data")

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "analysis"
    # Analysis job is queued, not executed inline by the route.
    mock_gemini_service.analyze_contract.assert_not_called()
