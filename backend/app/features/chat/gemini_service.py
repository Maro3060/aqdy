import os
import json
import logging
from typing import Any
from google import genai
from google.genai import types

logger = logging.getLogger(__name__)

class GeminiService:
    def __init__(self):
        api_key = os.environ.get("GEMINI_API_KEY")
        if not api_key:
            raise ValueError("GEMINI_API_KEY environment variable not set")
        self.client = genai.Client(api_key=api_key)
        self._load_prompts()

    def _load_prompts(self):
        """Load system prompts from files."""
        prompts_dir = os.path.join(os.path.dirname(__file__), "..", "..", "..", "prompts")
        
        with open(os.path.join(prompts_dir, "analysis_system.md"), "r") as f:
            self.analysis_prompt = f.read()
        
        with open(os.path.join(prompts_dir, "chat_system.md"), "r") as f:
            self.chat_prompt = f.read()

    def _validate_analysis_response(self, response: dict) -> bool:
        """Validate response against analysis-schema.md schema."""
        required_fields = [
            "schema_version", "prompt_version", "contract_title", "contract_type",
            "contract_language", "user_side", "risk_level", "summary", "parties",
            "party_balance", "flagged_clauses", "key_dates", "explanation_md"
        ]
        
        for field in required_fields:
            if field not in response:
                logger.warning(f"Missing required field in analysis response: {field}")
                return False
        
        # Validate enum fields
        valid_contract_types = {"employment", "rental", "sale", "service", "loan", "partnership", "nda", "other"}
        if response["contract_type"] not in valid_contract_types:
            logger.warning(f"Invalid contract_type: {response['contract_type']}")
            return False
        
        valid_languages = {"ar", "en"}
        if response["contract_language"] not in valid_languages:
            logger.warning(f"Invalid contract_language: {response['contract_language']}")
            return False
        
        valid_risk_levels = {"safe", "caution", "danger"}
        if response["risk_level"] not in valid_risk_levels:
            logger.warning(f"Invalid risk_level: {response['risk_level']}")
            return False
        
        valid_favors = {"balanced"}
        party_balance = response["party_balance"]
        if isinstance(party_balance.get("favors"), str):
            if party_balance["favors"] != "balanced":
                try:
                    int(party_balance["favors"])
                except ValueError:
                    logger.warning(f"Invalid party_balance.favors: {party_balance['favors']}")
                    return False
        elif party_balance.get("favors") != "balanced":
            logger.warning(f"Invalid party_balance.favors: {party_balance['favors']}")
            return False
        
        return True

    def _call_gemini_with_retry(self, prompt: str, system_instruction: str, schema: dict) -> dict:
        """Call Gemini with response schema and single retry on validation failure."""
        for attempt in range(2):
            try:
                response = self.client.models.generate_content(
                    model="gemini-3.1-flash",
                    contents=prompt,
                    config=types.GenerateContentConfig(
                        system_instruction=system_instruction,
                        response_mime_type="application/json",
                        response_schema=schema
                    )
                )
                
                # Parse the response
                if response.text:
                    result = json.loads(response.text)
                    return result
                else:
                    raise ValueError("Empty response from Gemini")
                    
            except Exception as e:
                logger.warning(f"Gemini call attempt {attempt + 1} failed: {e}")
                if attempt == 1:  # Last attempt
                    raise
        
        raise RuntimeError("Failed after retry")

    def analyze_contract(self, files: list, user_message: str) -> dict:
        """
        Analyze contract files using Gemini.
        
        Args:
            files: List of file paths or file objects
            user_message: User's text context
            
        Returns:
            Structured analysis response matching analysis-schema.md
        """
        # Prepare the prompt with file references and user message
        # Note: In production, we'd upload files to Gemini's file API
        # For now, we build a prompt that references the files
        prompt = f"User context: {user_message}\n\nAnalyze the attached contract files."
        
        # Define the response schema based on analysis-schema.md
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
                "parties": {
                    "type": "array",
                    "items": {
                        "type": "object",
                        "properties": {
                            "role": {"type": "string"},
                            "description": {"type": "string"}
                        },
                        "required": ["role", "description"]
                    }
                },
                "party_balance": {
                    "type": "object",
                    "properties": {
                        "favors": {"type": "string"},
                        "reason": {"type": "string"}
                    },
                    "required": ["favors", "reason"]
                },
                "flagged_clauses": {
                    "type": "array",
                    "items": {
                        "type": "object",
                        "properties": {
                            "title": {"type": "string"},
                            "quote": {"type": "string"},
                            "issue": {"type": "string"},
                            "suggestion": {"type": "string"},
                            "severity": {"type": "string", "enum": ["low", "medium", "high"]},
                            "category": {"type": "string", "enum": ["payment", "termination", "penalty", "liability", "renewal", "confidentiality", "non_compete", "jurisdiction", "hidden_fee", "other"]}
                        },
                        "required": ["title", "quote", "issue", "suggestion", "severity", "category"]
                    }
                },
                "key_dates": {
                    "type": "array",
                    "items": {
                        "type": "object",
                        "properties": {
                            "label": {"type": "string"},
                            "date": {"type": "string", "format": "date"},
                            "kind": {"type": "string", "enum": ["renewal", "notice", "payment", "end"]}
                        },
                        "required": ["label", "date", "kind"]
                    }
                },
                "explanation_md": {"type": "string"}
            },
            "required": [
                "schema_version", "prompt_version", "contract_title", "contract_type",
                "contract_language", "user_side", "risk_level", "summary", "parties",
                "party_balance", "flagged_clauses", "key_dates", "explanation_md"
            ]
        }
        
        # Call Gemini with retry
        result = self._call_gemini_with_retry(
            prompt=prompt,
            system_instruction=self.analysis_prompt,
            schema=analysis_schema
        )
        
        # Validate the response
        if not self._validate_analysis_response(result):
            raise ValueError("Response validation failed after retry")
        
        # Add schema_version and prompt_version if not present
        result.setdefault("schema_version", 1)
        result.setdefault("prompt_version", "analysis-1")
        
        return result

    def follow_up(self, analysis: dict, chat_history: list, user_message: str) -> str:
        """
        Handle follow-up questions about an already analyzed contract.
        
        Args:
            analysis: The stored analysis JSON
            chat_history: Recent chat history
            user_message: User's follow-up question
            
        Returns:
            Markdown response
        """
        # Build context from analysis and history
        context = f"Previous analysis:\n{json.dumps(analysis, ensure_ascii=False)}\n\n"
        if chat_history:
            context += "Recent chat history:\n"
            for msg in chat_history:
                context += f"{msg['role']}: {msg['content']}\n"
        context += f"\nUser question: {user_message}"
        
        # Call Gemini for follow-up (no schema, returns markdown)
        response = self.client.models.generate_content(
            model="gemini-3.1-flash",
            contents=context,
            config=types.GenerateContentConfig(
                system_instruction=self.chat_prompt
            )
        )
        
        return response.text or ""