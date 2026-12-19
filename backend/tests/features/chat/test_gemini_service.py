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


def test_follow_up_returns_empty_on_no_text(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        mock_response = MagicMock()
        mock_response.text = None
        mock_client.models.generate_content.return_value = mock_response

        service = GeminiService()
        assert service.follow_up({}, [], "q") == ""
