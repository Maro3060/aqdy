# Task: C2 Gemini service

- **Branch:** `backend/feature/chat/c2-gemini`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Implement Gemini service with system prompts, response schema, validation against `analysis-schema.md`, and single retry on failure.

## Scope declaration
Files expected to create/edit:
- `backend/app/features/chat/gemini_service.py`
- `backend/tests/features/chat/gemini/test_gemini.py`
- `docs/tasks/backend/feature/chat/c2-gemini.md`
- `backend/requirements.txt`

Out of scope: FilesService, endpoints, database models, other features.

## Tests to write first
- [x] Gemini client call with system prompt and response schema.
- [x] Schema validation against `analysis-schema.md` and single retry on failure.

## Steps / TODO
- [x] 1. Write tests for Gemini service validation and retry.
- [x] 2. Implement Gemini service using `google-genai`.
- [x] 3. Run pytest in backend/ and ensure all tests pass.
- [x] 4. Commit and push when task is finished.
