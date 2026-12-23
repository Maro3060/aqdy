import os
import re
import json
import logging
from datetime import datetime, time, timedelta, timezone
from typing import Optional
from zoneinfo import ZoneInfo
import httpx
from google import genai
from google.genai import errors as genai_errors
from google.genai import types

logger = logging.getLogger(__name__)

# Per-call limit so a hung Gemini request fails the job (ai_failed) instead of hanging it forever.
GEMINI_TIMEOUT_MS = 90_000
GEMINI_MODEL = "gemini-flash-latest"
# Gemini's per-day quotas reset at midnight Pacific time.
_QUOTA_ZONE = ZoneInfo("America/Los_Angeles")


def is_rate_limited(exc: Exception) -> bool:
    return isinstance(exc, genai_errors.APIError) and exc.code == 429


def is_daily_quota(exc: Exception) -> bool:
    """A 429 for the per-day quota (not the per-minute one): it lasts until the daily reset."""
    if not is_rate_limited(exc) or not isinstance(exc.details, dict):
        return False
    for detail in exc.details.get("error", {}).get("details", []):
        for violation in detail.get("violations", []):
            if "PerDay" in violation.get("quotaId", ""):
                return True
    return False


def next_quota_reset(after: datetime) -> datetime:
    """When the Gemini daily quota resets after `after`: the next midnight Pacific time, in UTC."""
    if after.tzinfo is None:
        after = after.replace(tzinfo=timezone.utc)
    local = after.astimezone(_QUOTA_ZONE)
    midnight = datetime.combine(local.date() + timedelta(days=1), time(0), tzinfo=_QUOTA_ZONE)
    return midnight.astimezone(timezone.utc)


def _is_retryable_follow_up_error(exc: Exception) -> bool:
    return (isinstance(exc, genai_errors.APIError) and exc.code == 503) or isinstance(
        exc, (httpx.TimeoutException, TimeoutError)
    )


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
            self._client = genai.Client(
                api_key=api_key, http_options=types.HttpOptions(timeout=GEMINI_TIMEOUT_MS)
            )
        return self._client

    @staticmethod
    def _prompts_dir() -> str:
        return os.path.join(os.path.dirname(__file__), "..", "..", "..", "prompts")

    @staticmethod
    def _parse_version(text: str) -> Optional[str]:
        match = re.search(r"^version:\s*(\S+)", text, re.MULTILINE)
        return match.group(1) if match else None

    def _load_prompts(self):
        """Load system prompts from files."""
        if self._analysis_prompt is not None:
            return

        prompts_dir = self._prompts_dir()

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

    @property
    def analysis_version(self) -> Optional[str]:
        self._load_prompts()
        return self._parse_version(self._analysis_prompt)

    @property
    def chat_version(self) -> Optional[str]:
        self._load_prompts()
        return self._parse_version(self._chat_prompt)

    @staticmethod
    def _detect_mime(header: bytes) -> str:
        if header.startswith(b"%PDF"):
            return "application/pdf"
        if header.startswith(b"\xff\xd8\xff"):
            return "image/jpeg"
        if header.startswith(b"\x89PNG\r\n\x1a\n"):
            return "image/png"
        if len(header) >= 12 and header[4:8] == b"ftyp" and header[8:12] in (
            b"heic",
            b"heix",
            b"mif1",
            b"msf1",
        ):
            return "image/heic"
        raise ValueError("Unsupported file type")

    @classmethod
    def _file_part(cls, path: str) -> types.Part:
        with open(path, "rb") as f:
            data = f.read()
        return types.Part.from_bytes(data=data, mime_type=cls._detect_mime(data[:32]))

    def _validate_analysis_response(self, response: dict) -> bool:
        """Validate response against analysis-schema.md schema."""
        if not isinstance(response, dict):
            return False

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
        if not isinstance(party_balance, dict):
            return False
        favors = party_balance.get("favors")
        # Allow "balanced" or an integer index into parties
        if favors != "balanced":
            if isinstance(favors, bool) or not isinstance(favors, int):
                return False
            parties = response["parties"]
            if not isinstance(parties, list) or not (0 <= favors < len(parties)):
                return False

        return True

    @staticmethod
    def _favors_to_int(result) -> None:
        balance = result.get("party_balance") if isinstance(result, dict) else None
        favors = balance.get("favors") if isinstance(balance, dict) else None
        if isinstance(favors, str) and favors.isdigit():
            balance["favors"] = int(favors)

    def _call_gemini_with_retry(self, contents: list, system_instruction: str, schema: dict) -> dict:
        """Call Gemini with response schema and retry on validation failure."""
        for attempt in range(2):
            try:
                response = self.client.models.generate_content(
                    model=GEMINI_MODEL,
                    contents=contents,
                    config=types.GenerateContentConfig(
                        system_instruction=system_instruction,
                        response_mime_type="application/json",
                        response_schema=schema
                    )
                )

                if not response.text:
                    raise ValueError("Empty response")

                result = json.loads(response.text)
                self._favors_to_int(result)
                if self._validate_analysis_response(result):
                    return result

                logger.warning("Gemini analysis validation failed: attempt=%d code=VALIDATION_FAILED", attempt + 1)
                if attempt == 1:
                    raise ValueError("Validation failed after retry")

            except Exception as exc:
                if is_rate_limited(exc):
                    logger.warning("Gemini analysis call failed: attempt=%d code=429", attempt + 1)
                    raise
                logger.warning("Gemini analysis call failed: attempt=%d code=GEN_API_ERR", attempt + 1)
                if attempt == 1:
                    raise

        raise RuntimeError("Failed after retry")

    def analyze_contract(self, files: list, user_message: str) -> dict:
        prompt = types.Part.from_text(text=f"User context: {user_message}\n\nAnalyze the attached contract files.")
        file_parts = [self._file_part(path) for path in files]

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
                "party_balance": {
                    "type": "object",
                    "properties": {
                        # google-genai rejects anyOf, so ask for a string; digits become an int below.
                        "favors": {
                            "type": "string",
                            "description": '"balanced", or the index of the favored party in parties as digits, e.g. "0"',
                        },
                        "reason": {"type": "string"},
                    },
                    "required": ["favors", "reason"],
                },
                "flagged_clauses": {"type": "array", "items": {"type": "object", "properties": {"title": {"type": "string"}, "quote": {"type": "string"}, "issue": {"type": "string"}, "suggestion": {"type": "string"}, "severity": {"type": "string", "enum": ["low", "medium", "high"]}, "category": {"type": "string", "enum": ["payment", "termination", "penalty", "liability", "renewal", "confidentiality", "non_compete", "jurisdiction", "hidden_fee", "other"]}}, "required": ["title", "quote", "issue", "suggestion", "severity", "category"]}},
                "key_dates": {"type": "array", "items": {"type": "object", "properties": {"label": {"type": "string"}, "date": {"type": "string", "format": "date"}, "kind": {"type": "string", "enum": ["renewal", "notice", "payment", "end"]}}, "required": ["label", "date", "kind"]}},
                "explanation_md": {"type": "string"}
            },
            "required": ["schema_version", "prompt_version", "contract_title", "contract_type", "contract_language", "user_side", "risk_level", "summary", "parties", "party_balance", "flagged_clauses", "key_dates", "explanation_md"]
        }

        result = self._call_gemini_with_retry(
            contents=[prompt, *file_parts],
            system_instruction=self.analysis_prompt,
            schema=analysis_schema
        )

        result.setdefault("schema_version", 1)
        result["prompt_version"] = self.analysis_version
        return result

    def follow_up(self, analysis: dict, chat_history: list, user_message: str) -> str:
        context = f"Previous analysis:\n{json.dumps(analysis, ensure_ascii=False)}\n\n"
        if chat_history:
            context += "Recent chat history:\n"
            for msg in chat_history:
                context += f"{msg['role']}: {msg['content']}\n"
        context += f"\nUser question: {user_message}"

        for attempt in range(2):
            try:
                response = self.client.models.generate_content(
                    model=GEMINI_MODEL,
                    contents=context,
                    config=types.GenerateContentConfig(system_instruction=self.chat_prompt)
                )
            except Exception as exc:
                status = exc.code if isinstance(exc, genai_errors.APIError) else None
                logger.warning(
                    "Gemini follow_up call failed: attempt=%d type=%s status=%s",
                    attempt + 1,
                    type(exc).__name__,
                    status,
                )
                if attempt == 0 and _is_retryable_follow_up_error(exc):
                    continue
                raise

            if response.text and response.text.strip():
                return response.text

            logger.warning("Gemini follow_up empty response: attempt=%d code=EMPTY_RESPONSE", attempt + 1)
            if attempt == 1:
                raise ValueError("Empty response")

        raise ValueError("Empty response")
