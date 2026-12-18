# Technical Documentation: C2 Gemini Service (AI Agent Guide)

## Overview
Technical reference for the `GeminiService` implementation under `backend/feature/chat/c2-gemini`.

## Purpose & Scope
Interacts with the Gemini API (`gemini-3.1-flash`) to:
1. **Analyze contracts**: Read images/PDF text, apply `analysis-system.md` system prompt, enforce output schema matching `docs/analysis-schema.md`, and execute a single retry on failure.
2. **Handle follow-ups**: Process follow-up chat queries using the stored analysis JSON context and chat history, applying `chat_system.md` to return formatted Markdown responses.

## Key Files
- Service implementation: `backend/app/features/chat/gemini_service.py`
- Unit tests: `backend/tests/features/chat/gemini/test_gemini.py`
- System prompts: `backend/prompts/analysis_system.md`, `backend/prompts/chat_system.md`

## Implementation Details
1. **Model**: Uses `gemini-3.1-flash`.
2. **Schema Validation**:
   - Enforces Pydantic/JSON schema matching `analysis-schema.md` for strict contract analysis outputs.
   - Validates enums (`contract_type`, `contract_language`, `risk_level`, `severity`, `category`, `kind`).
3. **Retry Logic**:
   - `_call_gemini_with_retry` automatically retries once upon network failures or schema/parsing errors.
4. **Environment**:
   - Requires `GEMINI_API_KEY` configured in `backend/.env`.
