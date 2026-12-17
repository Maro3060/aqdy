import pytest
from werkzeug.exceptions import BadRequest, RequestEntityTooLarge

from app.core.errors import ApiError


def _error(resp):
    assert resp.mimetype == "application/json"
    return resp.get_json()["error"]


def test_api_error_body(app):
    @app.get("/t/api-error")
    def boom():
        raise ApiError(403, "plan_limit_reached", "x")

    resp = app.test_client().get("/t/api-error")
    assert resp.status_code == 403
    assert resp.mimetype == "application/json"
    assert resp.get_json() == {"error": {"code": "plan_limit_reached", "message": "x"}}


def test_unknown_route_not_found(client):
    resp = client.get("/nope")
    assert resp.status_code == 404
    assert _error(resp)["code"] == "not_found"


def test_wrong_method_not_found(client):
    resp = client.post("/health")
    assert resp.status_code == 404
    assert _error(resp)["code"] == "not_found"


def test_bad_request_validation_failed(app):
    @app.get("/t/bad")
    def bad():
        raise BadRequest()

    resp = app.test_client().get("/t/bad")
    assert resp.status_code == 400
    assert _error(resp)["code"] == "validation_failed"


def test_too_large_file_too_large(app):
    @app.get("/t/large")
    def large():
        raise RequestEntityTooLarge()

    resp = app.test_client().get("/t/large")
    assert resp.status_code == 413
    assert _error(resp)["code"] == "file_too_large"


@pytest.mark.parametrize(
    ("status", "code"), [(415, "invalid_file_type"), (429, "rate_limited"), (401, "unauthorized")]
)
def test_other_contract_statuses(app, status, code):
    from flask import abort

    @app.get(f"/t/s{status}")
    def s():
        abort(status)

    resp = app.test_client().get(f"/t/s{status}")
    assert resp.status_code == status
    assert _error(resp)["code"] == code


def test_unhandled_internal_hides_text(app):
    app.config["PROPAGATE_EXCEPTIONS"] = False

    @app.get("/t/crash")
    def crash():
        raise ValueError("secret contract text")

    resp = app.test_client().get("/t/crash")
    assert resp.status_code == 500
    assert _error(resp)["code"] == "internal"
    assert "secret contract text" not in resp.get_data(as_text=True)


def test_unhandled_logs_location_not_message(app, caplog):
    app.config["PROPAGATE_EXCEPTIONS"] = False

    @app.get("/t/crash2")
    def crash2():
        raise ValueError("secret contract text")

    with caplog.at_level("ERROR"):
        app.test_client().get("/t/crash2")
    log = caplog.text
    assert "ValueError" in log
    assert "test_errors.py" in log and "crash2" in log
    assert "secret contract text" not in log
