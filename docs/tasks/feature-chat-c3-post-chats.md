# Task: C3 Chat Endpoints + Firebase Auth

- **Branch:** `feature/chat/c3-post-chats`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Add Firebase ID token auth to all chat routes (`POST /v1/chats`, `POST /v1/chats/{chat_id}/messages`, `GET /v1/jobs/{job_id}/events`) and replace hardcoded `user_id = "test-user"` with `g.user_id` from the verified token.
- **Dependencies:** C2 (GeminiService), C1 (FilesService) — both merged.
- **External (mocked until owner merges):** `check_and_count(user_id, "scan")` from MazenGomaa (B2) — not called yet in C3, placeholder only.

## Scope Declaration
- `backend/app/features/chat/routes.py` — add `@require_auth`, use `g.user_id`
- `backend/tests/features/chat/routes/test_routes.py` — add `fake_firebase`/`auth_header` fixtures, `Authorization` header on requests, `401` tests
- `docs/tasks/feature-chat-c3-post-chats.md`

## What Already Exists (from historical C3 merge)
- `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` handlers with `FilesService` + `JobRunner`
- `GET /v1/jobs/{job_id}/events` SSE endpoint
- `JobRunner.create_job`, `JobRunner.update_job_status`, `JobRunner.run_job`
- `user_id = "test-user"` hardcoded in all handlers (this is what C3 fixes)

## Tests to Write First
- [ ] `POST /v1/chats` without `Authorization` header → `401 unauthorized`
- [ ] `POST /v1/chats` with bad token → `401 unauthorized`
- [ ] `POST /v1/chats` with valid token → `202`, `g.user_id` used as `user_id`
- [ ] `POST /v1/chats/{chat_id}/messages` without token → `401`
- [ ] `POST /v1/chats/{chat_id}/messages` with valid token → `202`, ownership check uses `g.user_id`
- [ ] `GET /v1/jobs/{job_id}/events` without token → `401`
- [ ] Existing success/validation tests updated with `auth_header`

## Steps
1. Create branch `feature/chat/c3-post-chats` off `develop`.
2. `routes.py`:
   - Import `g` from Flask and `require_auth` from `app.core.auth`.
   - Add `@require_auth` decorator to `create_chat`, `post_message`, `stream_job_events`.
   - Replace `user_id = "test-user"` with `user_id = g.user_id` in both POST handlers.
   - Keep `_follow_up_result` helper and SSE answer/done streaming (from C5).
3. `tests/features/chat/routes/test_routes.py`:
   - Import `fake_firebase` and `auth_header` from `conftest` (already exist).
   - Add `auth_header` to all POST/GET requests in tests.
   - Add `fake_firebase` fixture to tests that need token verification.
   - Add `401` tests for missing token and bad token on all three endpoints.
4. `pytest` in `backend/` (`GEMINI_API_KEY=fake-key`, no `TEST_DATABASE_URL`): all pass, DB tests skipped.
5. Commit, push, open PR for review/merge into `develop`.

## Verification Details
- `pytest` in `backend/` → all chat tests pass, no `TEST_DATABASE_URL` set.
- `g.user_id` (Firebase uid) replaces `"test-user"` in `Chat`, `Message`, `Job` records.
- Missing or bad `Authorization: Bearer <token>` returns `401 {"error": {"code": "unauthorized", ...}}`.

## Preconditions (out of C3 lane — note, don't touch)
- `app.core.auth.require_auth` already exists (MazenGomaa's `auth.py`).
- `tests/conftest.py` already has `FakeFirebase`, `fake_firebase`, `auth_header` fixtures.
- C4 (background worker) will replace the inline `JobRunner.run_job` call in `post_message`; C3 does not touch that.

## Status
- Branch `feature/chat/c3-post-chats` created off `develop`.
- Implementation complete: `@require_auth` on all chat routes, `g.user_id` replaces `"test-user"`, 401 tests added.
- Verification: `pytest` in `backend/` → 91 passed, 46 skipped, no `TEST_DATABASE_URL`.

## Next
- Commit, push, open PR for review/merge into `develop`.
