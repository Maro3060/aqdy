import os
import json
import logging
from typing import Any, Optional
from google import genai
from google.genai import types

logger = logging.getLogger(__name__)

class GeminiService:
    def __init__(self):
        self._client: Optional[genai.Client] = None
        self._analysis_prompt: Optional[str] = None
        self._chat_prompt: Optional[str] = None

    @property
    def client(self) -> genai.Client:
        if self._client is None:
            api_key = os.environ.get("GEMINI_API_KEY")
            if not api_key:
                raise ValueError("GEMINI_API_KEY environment variable not set")
            self._client = genai.Client(api_key=api_key)
        return self._client

    def _load_prompts(self):
        """Load system prompts from files."""
        if self._analysis_prompt is not None:
            return

        prompts_dir = os.path.join(os.path.dirname(__file__), "..", "..", "..", "prompts")
        
        with open(os.path.join(prompts_dir, "analysis_system.md"), "r", encoding="utf-8") as f:
            self._analysis_prompt = f.read()
        
        with open(os.path.join(prompts_dir, "chat_system.md"), "r", encoding="utf-8") as f:
            self._chat_prompt = f.read()

    @property
    def analysis_prompt(self) -> str:
        self._load_prompts()
        return self._analysis_prompt

    @property
    def chat_prompt(self) -> str:
        self._load_prompts()
        return self._chat_prompt

    def _validate_analysis_response(self, response: dict) -> bool:
        """Validate response against analysis-schema.md schema."""
        required_fields = [
            "schema_version", "prompt_version", "contract_title", "contract_type",
            "contract_language", "user_side", "risk_level", "summary", "parties",
            "party_balance", "flagged_clauses", "key_dates", "explanation_md"
        ]
        
        for field in required_fields:
            if field not in response:
                return False
        
        # Validate enums/types
        if response["contract_type"] not in {"employment", "rental", "sale", "service", "loan", "partnership", "nda", "other"}:
            return False
        if response["contract_language"] not in {"ar", "en"}:
            return False
        if response["risk_level"] not in {"safe", "caution", "danger"}:
            return False
            
        party_balance = response["party_balance"]
        favors = party_balance.get("favors")
        # Allow "balanced" or integer index
        if favors != "balanced":
            try:
                int(favors)
            except (ValueError, TypeError):
                return False
        
        return True

    def _call_gemini_with_retry(self, prompt: str, system_instruction: str, schema: dict) -> dict:
        """Call Gemini with response schema and retry on validation failure."""
        for attempt in range(2):
            try:
                # TODO: Correctly handle files (e.g., File API)
                response = self.client.models.generate_content(
                    model="gemini-3.1-flash",
                    contents=prompt,
                    config=types.GenerateContentConfig(
                        system_instruction=system_instruction,
                        response_mime_type="application/json",
                        response_schema=schema
                    )
                )
                
                if not response.text:
                    raise ValueError("Empty response")
                    
                result = json.loads(response.text)
                if self._validate_analysis_response(result):
                    return result
                
                logger.warning(f"Validation failed attempt {attempt + 1}")
                if attempt == 1:
                    raise ValueError("Validation failed after retry")
                    
            except Exception as e:
                logger.warning(f"Gemini call error: ID unknown, error code: GEN_API_ERR")
                if attempt == 1:
                    raise
        
        raise RuntimeError("Failed after retry")

    def analyze_contract(self, files: list, user_message: str) -> dict:
        prompt = f"User context: {user_message}\n\nAnalyze the attached contract files."
        
        # Schema definition (omitted for brevity in this thought, kept identical to previous)
        analysis_schema = {
            "type": "object",
            "properties": {
                "schema_version": {"type": "integer"},
                "prompt_version": {"type": "string"},
                "contract_title": {"type": "string"},
                "contract_type": {"type": "string", "enum": ["employment", "rental", "sale", "service", "loan", "partnership", "nda", "other"]},
                "contract_language": {"type": "string", "enum": ["ar", "en"]},
                "user_side": {"type": "string", "nullable": True},
                "risk_level": {"type": "string", "enum": ["safe", "caution", "danger"]},
                "summary": {"type": "string"},
                "parties": {"type": "array", "items": {"type": "object", "properties": {"role": {"type": "string"}, "description": {"type": "string"}}, "required": ["role", "description"]}},
                "party_balance": {"type": "object", "properties": {"favors": {"type": "string"}, "reason": {"type": "string"}}, "required": ["favors", "reason"]},
                "flagged_clauses": {"type": "array", "items": {"type": "object", "properties": {"title": {"type": "string"}, "quote": {"type": "string"}, "issue": {"type": "string"}, "suggestion": {"type": "string"}, "severity": {"type": "string", "enum": ["low", "medium", "high"]}, "category": {"type": "string", "enum": ["payment", "termination", "penalty", "liability", "renewal", "confidentiality", "non_compete", "jurisdiction", "hidden_fee", "other"]}}, "required": ["title", "quote", "issue", "suggestion", "severity", "category"]}},
                "key_dates": {"type": "array", "items": {"type": "object", "properties": {"label": {"type": "string"}, "date": {"type": "string", "format": "date"}, "kind": {"type": "string", "enum": ["renewal", "notice", "payment", "end"]}}, "required": ["label", "date", "kind"]}},
                "explanation_md": {"type": "string"}
            },
            "required": ["schema_version", "prompt_version", "contract_title", "contract_type", "contract_language", "user_side", "risk_level", "summary", "parties", "party_balance", "flagged_clauses", "key_dates", "explanation_md"]
        }
        
        result = self._call_gemini_with_retry(
            prompt=prompt,
            system_instruction=self.analysis_prompt,
            schema=analysis_schema
        )
        
        result.setdefault("schema_version", 1)
        result.setdefault("prompt_version", "analysis-1")
        return result

    def follow_up(self, analysis: dict, chat_history: list, user_message: str) -> str:
        context = f"Previous analysis:\n{json.dumps(analysis, ensure_ascii=False)}\n\n"
        if chat_history:
            context += "Recent chat history:\n"
            for msg in chat_history:
                context += f"{msg['role']}: {msg['content']}\n"
        context += f"\nUser question: {user_message}"
        
        response = self.client.models.generate_content(
            model="gemini-3.1-flash",
            contents=context,
            config=types.GenerateContentConfig(system_instruction=self.chat_prompt)
        )
        
        return response.text or ""
