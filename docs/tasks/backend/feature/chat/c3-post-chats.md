# Task: C3 Chat Endpoints Integration
- **Branch:** `backend/feature/chat/c3-post-chats`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Implement `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` endpoints.
- **Dependencies:** C1 (FilesService), C2 (GeminiService).

## Scope Declaration
- `backend/app/features/chat/routes.py` (implementation)
- `backend/tests/features/chat/routes/test_routes.py` (tests)
- `docs/tasks/backend/feature/chat/c3-post-chats.md`

## Verification Details
- **Passed:** 3/3 tests in `test_routes.py` covering `POST /v1/chats` (success/failure) and `POST /v1/chats/{chat_id}/messages` (success).
- **Total:** 14/14 tests in `chat` feature pass (including file and gemini services).
- **Status:** Integrated `GeminiService` into `routes.py`, fixed tests to patch `GeminiService` during collection.

## Tests to Write First
- [x] `POST /v1/chats` with files (validation, job trigger, 202 response).
- [x] `POST /v1/chats/{chat_id}/messages` (validation, job trigger, 202 response).
- [x] Error cases (invalid files, empty input).

## Updates / Plan Adjustments
### Update 1: C2 Merged, integrate real Gemini and Files service
- Remove mock implementations in chat services.
- Connect real C2 `GeminiService` and C1 `FilesService`.
- Run pytest verification.

- [x] 1. Define DB models for Chat/Message (if needed).
- [x] 2. Implement route handlers.
- [x] 3. Integrate with `FilesService` and `GeminiService`.
- [x] 4. Run `pytest` in `backend/`.
- [x] 5. Commit and push.
