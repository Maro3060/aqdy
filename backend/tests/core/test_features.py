import pytest
from flask import Flask

from app.features import register_features


@pytest.fixture
def fake_packages(tmp_path, monkeypatch):
    good = tmp_path / "fakefeats"
    (good / "with_bp").mkdir(parents=True)
    (good / "no_bp").mkdir()
    (good / "__init__.py").write_text("")
    (good / "no_bp" / "__init__.py").write_text("")
    (good / "with_bp" / "__init__.py").write_text(
        "from flask import Blueprint\n"
        "bp = Blueprint('with_bp', __name__)\n"
        "@bp.get('/v1/ping')\n"
        "def ping():\n"
        "    return {'pong': True}\n"
    )
    bad = tmp_path / "fakefeats_bad"
    (bad / "broken").mkdir(parents=True)
    (bad / "__init__.py").write_text("")
    (bad / "broken" / "__init__.py").write_text("raise ImportError('boom')\n")
    monkeypatch.syspath_prepend(str(tmp_path))
    return tmp_path


def test_register_features_registers_bp(fake_packages):
    app = Flask(__name__)
    assert register_features(app, "fakefeats") == ["with_bp"]
    resp = app.test_client().get("/v1/ping")
    assert resp.status_code == 200
    assert resp.get_json() == {"pong": True}


def test_skips_package_without_bp(fake_packages):
    app = Flask(__name__)
    register_features(app, "fakefeats")
    assert "no_bp" not in app.blueprints


def test_import_error_propagates(fake_packages):
    app = Flask(__name__)
    with pytest.raises(ImportError, match="boom"):
        register_features(app, "fakefeats_bad")

