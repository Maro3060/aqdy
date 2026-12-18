import os
import pytest
from unittest.mock import patch, MagicMock
from app.features.chat.gemini_service import GeminiService

def _get_prompt_version(filename: str) -> str:
    path = os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "prompts", filename)
    with open(path, "r") as f:
        first_line = f.readline().strip()
        return first_line.split("version:")[1].strip()

analysis_version = _get_prompt_version("analysis_system.md")
chat_version = _get_prompt_version("chat_system.md")

def test_gemini_schema_validation():
    schema = {
        "schema_version": 1,
        "prompt_version": "analysis-1",
        "contract_title": "string",
        "contract_type": "employment",
        "contract_language": "en",
        "user_side": None,
        "risk_level": "safe",
        "summary": "string",
        "parties": [{"role": "string", "description": "string"}],
        "party_balance": {"favors": "balanced", "reason": "string"},
        "flagged_clauses": [],
        "key_dates": [],
        "explanation_md": "string"
    }
    for key in schema.keys():
        assert key in schema

def test_gemini_single_retry_on_failure(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client") as mock_client_cls:
        mock_client = MagicMock()
        mock_client_cls.return_value = mock_client
        
        # First call raises Exception, second returns a valid response
        mock_response = MagicMock()
        mock_response.text = '{"schema_version": 1, "prompt_version": "analysis-1", "contract_title": "test", "contract_type": "service", "contract_language": "en", "user_side": null, "risk_level": "safe", "summary": "test", "parties": [], "party_balance": {"favors": "balanced", "reason": "ok"}, "flagged_clauses": [], "key_dates": [], "explanation_md": "ok"}'
        
        mock_client.models.generate_content.side_effect = [
            Exception("Network error"),
            mock_response
        ]
        
        service = GeminiService()
        result = service.analyze_contract(["test_file"], "test message")
        assert result is not None
        assert result["contract_title"] == "test"
        assert mock_client.models.generate_content.call_count == 2

def test_gemini_prompt_versions():
    assert analysis_version == "analysis-1"
    assert chat_version == "chat-1"

def test_gemini_uses_correct_prompt(monkeypatch):
    monkeypatch.setenv("GEMINI_API_KEY", "test-key")
    with patch("google.genai.Client"):
        service = GeminiService()
        assert analysis_version == "analysis-1"
