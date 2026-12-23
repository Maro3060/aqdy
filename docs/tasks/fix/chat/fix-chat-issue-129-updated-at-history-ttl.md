# Task: Bump chats.updated_at on new message, trim follow-up history, TTL-clean _jobs (#129 PR 3)

- **Branch:** `fix/chat/issue-129-updated-at-history-ttl`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:**
  1. Bump `chats.updated_at` whenever a new message is added (`POST /v1/chats` and `POST /v1/chats/{id}/messages`) so the chat list sorts by latest activity.
  2. Trim follow-up history to a bounded window and drop the duplicate current user message (it is already passed separately to `gemini_service.follow_up`).
  3. TTL-clean terminal (completed/failed) jobs from `JobRunner._jobs` so the in-memory index cannot grow without bound.
- **Dependencies:** C3 (post_message), C4 (job runner) — merged to develop. PR 1 (#135) and PR 2 (#136) open against `develop`, not yet merged; this branch is cut from `origin/develop`.
- **Lane:** `backend/app/features/chat/**`, `backend/tests/features/chat/**` — all changes in lane.

## Scope Declaration
- `backend/app/features/chat/routes.py` — `chat.updated_at = now` after adding a message in both `create_chat` and `post_message`.
- `backend/app/features/chat/services/__init__.py` — `JobRunner.FOLLOW_UP_HISTORY_LIMIT`; `_run_follow_up` trims history + drops duplicate user message; `_JOBS_TTL` + `_purge_terminal_jobs`; purge called in `create_job`.
- `backend/tests/features/chat/routes/test_routes.py` — `chat.updated_at` bumped on new message (create + message).
- `backend/tests/features/chat/test_job_runner.py` — follow-up history trimmed + duplicate dropped; `_jobs` TTL purge removes old terminal jobs, keeps recent terminal and non-terminal.
- `docs/tasks/fix/chat/fix-chat-issue-129-updated-at-history-ttl.md` — this file.

## Out of scope (proposed only, never edited — protected / out of lane)
- `backend/worker.py` — `worker_error` → `internal` (line 48) and delete-or-document as unused. Outside `backend/app/features/chat/**`; not owned in `docs/team-plan.md`. Proposed in "Shared-code proposals" and PR description only.

## Tests to Write First
- [x] `test_create_chat_bumps_chat_updated_at` — `create_chat` sets `chat.updated_at`.
- [x] `test_post_message_bumps_chat_updated_at` — `post_message` sets `chat.updated_at`.
- [x] `test_run_job_follow_up_trims_history_and_drops_duplicate` — `follow_up` called with trimmed history excluding current user message.
- [x] `test_purge_terminal_jobs_ttl` — old terminal removed, recent terminal + non-terminal kept.
- [x] `test_purge_terminal_jobs_skips_mock_jobs` — no crash when `_jobs` holds mock jobs.

## Steps / TODO
Each step ends with: analyze + tests, tick here, commit, push.
- [x] 1. Write/update tests first.
- [x] 2. Implement code (routes.py, services/__init__.py).
- [x] 3. Run `pytest backend/`; 198 passed, 211 skipped; only pre-existing PDF/pypdf collection errors, unrelated.
- [x] 4. Commit, push, open PR against `develop`.
- [x] Final: definition of done (AGENTS.md section 11) — chat tests pass, lane respected, worker.py proposed not edited.

## Shared-code proposals
Changes needed in protected / out-of-lane paths. Do **not** apply; the dev decides. Copy into PR description.

### Proposal: `backend/worker.py` — replace `worker_error` with `internal` and document/delete unused file
- File: `backend/worker.py`, line 48
- Why: `worker_error` is not a contract code (`docs/api-contract.md`, Errors: 500 `internal`). Job failures surface via SSE as `job.error_code or "internal"`.
- Note: `backend/worker.py` is outside `amr0khaled`'s lane (`backend/app/features/chat/**`); not owned by any dev in `docs/team-plan.md`.
```diff
-                     JobRunner.update_job_status(job_id, "failed", "worker_error")
+                     JobRunner.update_job_status(job_id, "failed", "internal")
```
- Separately: delete `backend/worker.py` (unused by Render setup; jobs run via `JobRunner.start` in the app) or document it as unused.

## Progress log
- 2026-12-21: branch `fix/chat/issue-129-updated-at-history-ttl` cut from `origin/develop`; task file created.
- 2026-12-21: tests written + code implemented; `pytest backend/` 198 passed, 211 skipped; committing and pushing PR 3.
