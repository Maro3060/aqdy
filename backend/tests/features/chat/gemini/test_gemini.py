import json
import os
from unittest.mock import MagicMock, patch

import pytest

from app.features.chat.gemini_service import GeminiService


def _get_prompt_version(filename: str) -> str:
    path = os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "prompts", filename)
    with open(path, "r", encoding="utf-8") as f:
        first_line = f.readline().strip()
        return first_line.split("version:")[1].strip()


analysis_version = _get_prompt_version("analysis_system.md")
chat_version = _get_prompt_version("chat_system.md")


def _valid_analysis(**overrides) -> dict:
    result = {
        "schema_version": 1,
        "prompt_version": "analysis-1",
        "contract_title": "test",
        "contract_type": "service",
        "contract_language": "en",
        "user_side": None,
        "risk_level": "safe",
        "summary": "test",
        "parties": [{"role": "client", "description": "hiring party"}],
        "party_balance": {"favors": "balanced", "reason": "ok"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "ok",
    }
    result.update(overrides)
    return result


def test_gemini_schema_validation():
    service = GeminiService()
    assert service._validate_analysis_response(_valid_analysis())
    assert service._validate_analysis_response(_valid_analysis(party_balance={"favors": 0, "reason": "ok"}))
    assert not service._validate_analysis_response(_valid_analysis(party_balance={"favors": 1, "reason": "ok"}))
    assert not service._validate_analysis_response(_valid_analysis(party_balance={"favors": True, "reason": "ok"}))
    assert not service._validate_analysis_response(_valid_analysis(party_balance={"favors": "client", "reason": "ok"}))
    assert not service._validate_analysis_response(_valid_analysis(contract_type="unknown"))
    assert not service._validate_analysis_response({k: v for k, v in _valid_analysis().items() if k != "summary"})


def test_gemini_single_retry_on_failure(monkeypatch, tmp_path):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    contract = tmp_path / "contract.pdf"
    contract.write_bytes(b"%PDF-1.4 test contract")

    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client

        mock_response = MagicMock()
        mock_response.text = json.dumps(_valid_analysis())

        mock_client.models.generate_content.side_effect = [
            Exception("Network error"),
            mock_response,
        ]

        service = GeminiService()
        result = service.analyze_contract([str(contract)], "test message")
        assert result["contract_title"] == "test"
        assert mock_client.models.generate_content.call_count == 2


def test_gemini_prompt_versions():
    assert analysis_version == "analysis-1"
    assert chat_version == "chat-1"


def test_gemini_uses_correct_prompt():
    service = GeminiService()
    assert service.analysis_version == analysis_version
    assert service.chat_version == chat_version
    assert service.analysis_prompt.startswith("version: analysis-1")
    assert service.chat_prompt.startswith("version: chat-1")
    assert service.analysis_prompt != service.chat_prompt
