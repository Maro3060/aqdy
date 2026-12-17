import pytest

from app import create_app
from app.core.config import Settings


@pytest.fixture
def settings():
    return Settings(
        database_url="postgresql+psycopg://test:test@localhost:5432/test",
        firebase_project_id="test-project",
        firebase_credentials=None,
        testing=True,
    )


@pytest.fixture
def app(settings):
    return create_app(settings)


@pytest.fixture
def client(app):
    return app.test_client()
