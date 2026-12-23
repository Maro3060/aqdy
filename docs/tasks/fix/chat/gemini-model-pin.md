# Task: pin the Gemini model to gemini-2.5-flash

- **Branch:** `fix/chat/gemini-model-pin`
- **Feature:** `chat` (backend)
- **Dev:** MazenGomaa
- **Goal:** analyses and follow-ups work again. Since 2026-12-22 the alias `gemini-flash-latest` gets no
  reply (a one-word prompt times out after 40 s, twice), so every analysis ends `ai_failed` on Render.
  With the same key `gemini-2.5-flash` answers in 1 s. Pin that fixed model (owner's choice) so the
  alias cannot move under us again.

## Scope declaration

- `backend/app/features/chat/gemini_service.py` (the `GEMINI_MODEL` constant only)
- `backend/tests/features/chat/test_gemini_service.py` (the model test)
- this file

Out of scope: a `GEMINI_MODEL` env var, the timeout, prompts, `google-genai` version.

## UI reference

None.

## Tests to write first

- [x] Analysis and follow-up both call `gemini-2.5-flash`.

## Steps / TODO

- [x] 1. Test above, failing for the right reason.
- [x] 2. Change the constant; full `pytest` passes; real-API analysis of a made-up contract finishes under 90 s.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- `tests/features/chat/routes/test_job_flow_db.py::test_completed_analysis_creates_notification_row_in_db`
  fails on `develop` too (needs the test database, so CI does not run it): the push data now carries
  `type`, the test still expects only `chat_id` and `notification_id`. Filed as an issue.

## Progress log

- 2026-12-22: task file and failing test. Fix: pytest all pass except the pre-existing DB test above
  (also fails without this change). Real API, made-up contract: analysis 6.6 s (favors int), follow-up 2.6 s.
