# Task: C5 Follow-ups

- **Branch:** `feature/chat/c5-follow-ups`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Text-only messages in an existing chat trigger a follow-up: Flask loads the stored analysis + recent chat history, calls Gemini via the chat system prompt, streams the Markdown answer over SSE, and saves it as an assistant message.
- **Dependencies:** C2 (GeminiService), C3 (chat endpoints), C4 (jobs/SSE scaffolding)

## Scope Declaration
- `backend/app/features/chat/routes.py` — follow-up branch, trigger job run
- `backend/app/features/chat/services/__init__.py` — JobRunner.run_job for follow_up
- `backend/app/features/chat/gemini_service.py` — follow_up (verify, no change expected)
- `backend/tests/features/chat/routes/test_routes.py` — follow-up tests
- `backend/tests/features/chat/test_gemini_service.py` — follow_up tests
- `docs/tasks/feature-chat-c5-follow-ups.md`

## Verification Details
- `pytest` in `backend/` with `GEMINI_API_KEY=fake-key`, no `TEST_DATABASE_URL`: all pass, DB tests skipped.
- Follow-up 202 with kind=follow_up; follow-up on chat with no stored analysis → error; SSE answer streaming.

## Tests to Write First
- [ ] POST /v1/chats/{chat_id}/messages text-only → 202 kind=follow_up, job created
- [ ] Follow-up on chat with no stored analysis → error (ai_failed)
- [ ] SSE answer events then done for follow-up job
- [ ] gemini_service.follow_up unit tests

## Preconditions (out of c5 lane — note, don't touch)
- Firebase require_auth replacing hardcoded `user_id = "test-user"` — C3/C4.
- Background job worker — C4 (run_job is synchronous for now, callable from worker later).
- An Analysis record must exist for the chat before a follow-up can run.

## Status
- Branch `feature/chat/c5-follow-ups` created from `develop`.
- Implementation complete: follow-up execution in JobRunner.run_job, route wiring, SSE answer streaming, unit tests.
- Verification: `pytest` in `backend/` -> 89 passed, 46 skipped, no TEST_DATABASE_URL.

## Next
- Commit and push.
