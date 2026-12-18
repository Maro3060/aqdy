import io
import pytest
import uuid
from unittest.mock import patch

from firebase_admin import auth as fb_auth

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


def test_create_chat_success(client, mock_session, mock_files_service, mock_gemini_service,
                             fake_firebase, auth_header):
    # Setup mock to return an object with an ID
    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()

    mock_session.add.side_effect = mock_add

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
    # Analysis job is queued, not executed inline by the route.
    mock_gemini_service.analyze_contract.assert_not_called()


def test_create_chat_no_files_401_without_token(client, fake_firebase):
    data = {
        "text": "Hello without files"
    }
    response = client.post("/v1/chats", data=data, content_type="multipart/form-data")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"


def test_create_chat_no_files(client, mock_session, mock_files_service, mock_gemini_service,
                              fake_firebase, auth_header):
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


def test_post_message_follow_up(client, mock_session, mock_gemini_service,
                                fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    mock_chat = Chat(id=chat_id, user_id="user-1", title="Test Chat")
    mock_session.get.return_value = mock_chat

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()
    mock_session.add.side_effect = mock_add

    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data,
                           content_type="multipart/form-data", headers=auth_header)

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "follow_up"
    assert json_data["chat_id"] == str(chat_id)
    assert mock_session.commit.called
    # Follow-up job is queued, not executed inline by the route.
    mock_gemini_service.follow_up.assert_not_called()


def test_post_message_wrong_owner_404(client, mock_session, fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    # Chat owned by a different user
    mock_chat = Chat(id=chat_id, user_id="other-user", title="Test Chat")
    mock_session.get.return_value = mock_chat

    data = {
        "text": "What does section 5 mean?"
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data,
                           content_type="multipart/form-data", headers=auth_header)

    assert response.status_code == 404
    assert response.get_json()["code"] == "not_found"


def test_post_message_analysis(client, mock_session, mock_files_service, mock_gemini_service,
                               fake_firebase, auth_header):
    chat_id = uuid.uuid4()
    mock_chat = Chat(id=chat_id, user_id="user-1", title="Test Chat")
    mock_session.get.return_value = mock_chat

    def mock_add(obj):
        if not hasattr(obj, "id") or obj.id is None:
            obj.id = uuid.uuid4()
    mock_session.add.side_effect = mock_add

    data = {
        "text": "Please analyze",
        "files": (io.BytesIO(b"%PDF-1.4 test"), "contract.pdf")
    }
    response = client.post(f"/v1/chats/{chat_id}/messages", data=data,
                           content_type="multipart/form-data", headers=auth_header)

    assert response.status_code == 202
    json_data = response.get_json()
    assert json_data["kind"] == "analysis"
    # Analysis job is queued, not executed inline by the route.
    mock_gemini_service.analyze_contract.assert_not_called()


def test_stream_job_events_no_token_401(client, fake_firebase):
    job_id = uuid.uuid4()
    response = client.get(f"/v1/jobs/{job_id}/events")
    assert response.status_code == 401
    assert response.get_json()["error"]["code"] == "unauthorized"
