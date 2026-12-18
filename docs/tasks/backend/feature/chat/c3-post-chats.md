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

## Tests to Write First
- [ ] `POST /v1/chats` with files (validation, job trigger, 202 response).
- [ ] `POST /v1/chats/{chat_id}/messages` (validation, job trigger, 202 response).
- [ ] Error cases (invalid files, empty input).

## Steps / TODO
- [ ] 1. Define DB models for Chat/Message (if needed).
- [ ] 2. Implement route handlers.
- [ ] 3. Integrate with `FilesService` and `GeminiService`.
- [ ] 4. Run `pytest` in `backend/`.
- [ ] 5. Commit and push.
