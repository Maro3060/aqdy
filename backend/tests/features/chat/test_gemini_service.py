import json
import logging
from unittest.mock import MagicMock, patch

import pytest

from google.genai import types

from app.features.chat.gemini_service import GEMINI_TIMEOUT_MS, GeminiService


def _valid_analysis(**overrides) -> dict:
    result = {
        "schema_version": 1,
        "prompt_version": "analysis-1",
        "contract_title": "Employment contract",
        "contract_type": "employment",
        "contract_language": "en",
        "user_side": "employee",
        "risk_level": "caution",
        "summary": "test summary",
        "parties": [{"role": "employer", "description": "company"}, {"role": "employee", "description": "person"}],
        "party_balance": {"favors": 1, "reason": "favors employee"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "explanation",
    }
    result.update(overrides)
    return result


def _response(text: str) -> MagicMock:
    response = MagicMock()
    response.text = text
    return response


def test_client_is_created_lazily(monkeypatch):
    monkeypatch.delenv("GEMINI_API_KEY", raising=False)
    service = GeminiService()
    with pytest.raises(ValueError):
        _ = service.client

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client_cls.return_value = MagicMock()
        assert service.client is service.client
        mock_client_cls.assert_called_once_with(
            api_key="test-key", http_options=types.HttpOptions(timeout=GEMINI_TIMEOUT_MS)
        )


def test_analyze_contract_attaches_files(monkeypatch, tmp_path):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")
    png = tmp_path / "clause.png"
    png.write_bytes(b"\x89PNG\r\n\x1a\n test image")

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.return_value = _response(json.dumps(_valid_analysis()))

        service = GeminiService()
        service.analyze_contract([str(pdf), str(png)], "review this")

        call = mock_client.models.generate_content.call_args
        contents = call.kwargs["contents"]
        assert "review this" in contents[0].text
        assert contents[1].inline_data.mime_type == "application/pdf"
        assert contents[1].inline_data.data == pdf.read_bytes()
        assert contents[2].inline_data.mime_type == "image/png"
        assert contents[2].inline_data.data == png.read_bytes()


def test_validation_failure_retries_once(monkeypatch, tmp_path):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")

    invalid = _valid_analysis(risk_level="unknown")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [
            _response(json.dumps(invalid)),
            _response(json.dumps(_valid_analysis())),
        ]

        service = GeminiService()
        result = service.analyze_contract([str(pdf)], "review this")
        assert result["contract_title"] == "Employment contract"
        assert mock_client.models.generate_content.call_count == 2


def test_validation_failure_twice_raises(monkeypatch, tmp_path):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")

    invalid = _valid_analysis(risk_level="SENSITIVE_MARKER")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [
            _response(json.dumps(invalid)),
            _response(json.dumps(invalid)),
        ]

        service = GeminiService()
        with pytest.raises(ValueError):
            service.analyze_contract([str(pdf)], "review this")
        assert mock_client.models.generate_content.call_count == 2


def test_prompt_version_comes_from_prompt_file(monkeypatch, tmp_path):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.return_value = _response(
            json.dumps(_valid_analysis(prompt_version="model-garbage"))
        )

        service = GeminiService()
        result = service.analyze_contract([str(pdf)], "review this")
        assert result["prompt_version"] == "analysis-1"


def test_logs_do_not_contain_ai_output(monkeypatch, tmp_path, caplog):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")

    invalid = _valid_analysis(risk_level="SENSITIVE_MARKER")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [
            _response(json.dumps(invalid)),
            _response(json.dumps(invalid)),
        ]

        service = GeminiService()
        with caplog.at_level(logging.WARNING):
            with pytest.raises(ValueError):
                service.analyze_contract([str(pdf)], "review this")

        assert "SENSITIVE_MARKER" not in caplog.text
        assert "VALIDATION_FAILED" in caplog.text


def test_follow_up_uses_chat_prompt_and_history(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    analysis = {"contract_title": "test", "risk_level": "safe"}
    history = [{"role": "user", "content": "What does section 5 mean?"}]
    user_message = "Explain the termination clause."

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_response = MagicMock()
        mock_response.text = "The termination clause..."
        mock_client.models.generate_content.return_value = mock_response

        service = GeminiService()
        result = service.follow_up(analysis, history, user_message)

        assert result == "The termination clause..."
        call = mock_client.models.generate_content.call_args
        assert call.kwargs["config"].system_instruction == service.chat_prompt
        contents = call.kwargs["contents"]
        assert "Explain the termination clause." in contents
        assert "Previous analysis:" in contents
        assert "Recent chat history:" in contents
        assert "What does section 5 mean?" in contents


def test_follow_up_returns_empty_on_no_text(monkeypatch, caplog):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_response = MagicMock()
        mock_response.text = None
        mock_client.models.generate_content.return_value = mock_response

        service = GeminiService()
        with caplog.at_level(logging.WARNING):
            with pytest.raises(ValueError, match="Empty response"):
                service.follow_up({}, [], "SECRET_Q")

    assert mock_client.models.generate_content.call_count == 2
    assert "EMPTY_RESPONSE" in caplog.text
    assert "SECRET_Q" not in caplog.text


def _api_error(code: int, message: str = "SECRET_BODY"):
    import httpx
    from google.genai import errors as genai_errors

    cls = genai_errors.ClientError if 400 <= code < 500 else genai_errors.ServerError
    return cls(code, httpx.Response(code, json={"error": {"message": message, "status": "ERR"}}))


def test_follow_up_retries_once_on_503_then_succeeds(monkeypatch, caplog):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [
            _api_error(503, "SECRET_503"),
            _response("Recovered answer."),
        ]

        with caplog.at_level(logging.WARNING):
            result = GeminiService().follow_up({}, [], "SECRET_Q")

    assert result == "Recovered answer."
    assert mock_client.models.generate_content.call_count == 2
    assert "503" in caplog.text
    assert "SECRET_503" not in caplog.text
    assert "SECRET_Q" not in caplog.text
    assert "Recovered answer." not in caplog.text


def test_follow_up_retries_once_on_timeout_then_succeeds(monkeypatch):
    import httpx

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    for err in (httpx.ReadTimeout("timed out"), TimeoutError("timed out")):
        with patch("google.genai.Client") as mock_client_cls:
            mock_client = MagicMock()
            mock_client_cls.return_value = mock_client
            mock_client.models.generate_content.side_effect = [err, _response("After timeout.")]
            result = GeminiService().follow_up({}, [], "q")

        assert result == "After timeout."
        assert mock_client.models.generate_content.call_count == 2


def test_follow_up_raises_after_two_503s(monkeypatch):
    from google.genai import errors as genai_errors

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [_api_error(503), _api_error(503)]
        with pytest.raises(genai_errors.ServerError):
            GeminiService().follow_up({}, [], "q")

    assert mock_client.models.generate_content.call_count == 2


def test_follow_up_does_not_retry_429(monkeypatch):
    from google.genai import errors as genai_errors

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = _api_error(429)
        with pytest.raises(genai_errors.ClientError):
            GeminiService().follow_up({}, [], "q")

    assert mock_client.models.generate_content.call_count == 1


def test_follow_up_does_not_retry_other_errors(monkeypatch):
    from google.genai import errors as genai_errors

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    for code in (400, 500, 502, 504):
        with patch("google.genai.Client") as mock_client_cls:
            mock_client = MagicMock()
            mock_client_cls.return_value = mock_client
            mock_client.models.generate_content.side_effect = _api_error(code)
            with pytest.raises(genai_errors.APIError):
                GeminiService().follow_up({}, [], "q")

        assert mock_client.models.generate_content.call_count == 1


def test_follow_up_retries_once_on_empty_or_whitespace(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = [_response("   \n\t "), _response("Real answer.")]
        result = GeminiService().follow_up({}, [], "q")

    assert result == "Real answer."
    assert mock_client.models.generate_content.call_count == 2


def _keys(node) -> set:
    if isinstance(node, dict):
        return set(node) | {k for v in node.values() for k in _keys(v)}
    if isinstance(node, list):
        return {k for v in node for k in _keys(v)}
    return set()


def _analyze(monkeypatch, tmp_path, analysis: dict):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.return_value = _response(json.dumps(analysis))
        result = GeminiService().analyze_contract([str(pdf)], "review this")
    return result, mock_client.models.generate_content.call_args


def test_request_schema_has_no_any_of(monkeypatch, tmp_path):
    # google-genai rejects anyOf for the Gemini API before the request is sent.
    _, call = _analyze(monkeypatch, tmp_path, _valid_analysis())
    schema = call.kwargs["config"].response_schema
    assert "anyOf" not in _keys(schema)
    assert schema["properties"]["party_balance"]["properties"]["favors"]["type"] == "string"


def test_favors_digits_become_int(monkeypatch, tmp_path):
    result, _ = _analyze(monkeypatch, tmp_path, _valid_analysis(party_balance={"favors": "1", "reason": "r"}))
    assert result["party_balance"]["favors"] == 1


def test_favors_balanced_stays(monkeypatch, tmp_path):
    result, _ = _analyze(monkeypatch, tmp_path, _valid_analysis(party_balance={"favors": "balanced", "reason": "r"}))
    assert result["party_balance"]["favors"] == "balanced"


def test_both_calls_use_an_existing_model(monkeypatch, tmp_path):
    _, call = _analyze(monkeypatch, tmp_path, _valid_analysis())
    assert call.kwargs["model"] == "gemini-flash-latest"

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.return_value = _response("answer")
        GeminiService().follow_up({}, [], "q")
    assert mock_client.models.generate_content.call_args.kwargs["model"] == "gemini-flash-latest"


def test_analyze_contract_429_does_not_retry(monkeypatch, tmp_path, caplog):
    import httpx
    from google.genai import errors as genai_errors

    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    pdf = tmp_path / "contract.pdf"
    pdf.write_bytes(b"%PDF-1.4 test contract")
    err_429 = genai_errors.ClientError(
        429, httpx.Response(429, json={"error": {"message": "SECRET_QUOTA_MSG", "status": "RESOURCE_EXHAUSTED"}})
    )

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_client.models.generate_content.side_effect = err_429

        with caplog.at_level(logging.WARNING):
            with pytest.raises(genai_errors.APIError) as exc_info:
                GeminiService().analyze_contract([str(pdf)], "review this")

    assert exc_info.value.code == 429
    assert mock_client.models.generate_content.call_count == 1
    assert "429" in caplog.text
    assert "SECRET_QUOTA_MSG" not in caplog.text


def _quota_error(quota_id: str):
    import httpx
    from google.genai import errors as genai_errors

    body = {"error": {"code": 429, "message": "m", "status": "RESOURCE_EXHAUSTED", "details": [
        {"@type": "type.googleapis.com/google.rpc.QuotaFailure",
         "violations": [{"quotaId": quota_id}]},
        {"@type": "type.googleapis.com/google.rpc.RetryInfo", "retryDelay": "32782s"},
    ]}}
    return genai_errors.ClientError(429, httpx.Response(429, json=body))


def test_is_daily_quota_true_for_per_day_quota():
    from app.features.chat.gemini_service import is_daily_quota

    assert is_daily_quota(_quota_error("GenerateRequestsPerDayPerProjectPerModel-FreeTier"))


def test_is_daily_quota_false_for_per_minute_quota_and_other_errors():
    from app.features.chat.gemini_service import is_daily_quota

    assert not is_daily_quota(_quota_error("GenerateRequestsPerMinutePerProjectPerModel-FreeTier"))
    assert not is_daily_quota(ValueError("x"))


def test_next_quota_reset_is_next_pacific_midnight():
    from datetime import datetime, timezone

    from app.features.chat.gemini_service import next_quota_reset

    # Winter (PST, UTC-8) and summer (PDT, UTC-7).
    assert next_quota_reset(datetime(2026, 12, 20, 22, 53, tzinfo=timezone.utc)) == datetime(
        2026, 12, 21, 8, 0, tzinfo=timezone.utc)
    assert next_quota_reset(datetime(2026, 7, 1, 12, 0, tzinfo=timezone.utc)) == datetime(
        2026, 7, 2, 7, 0, tzinfo=timezone.utc)
    # Naive times are UTC (as in some tests); just after midnight PT waits a full day.
    assert next_quota_reset(datetime(2026, 12, 21, 8, 1)) == datetime(2026, 12, 22, 8, 0, tzinfo=timezone.utc)
