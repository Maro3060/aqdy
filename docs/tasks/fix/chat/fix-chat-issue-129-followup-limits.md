# Task: Reject follow-up with no analysis, enforce 20 MB total, validate text (#129 PR 2)

- **Branch:** `fix/chat/issue-129-followup-limits`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** `POST /v1/chats/{chat_id}/messages` rejects a follow-up when the chat has no stored analysis (`400 validation_failed`), rejects blank text and text over 4,000 chars (`400 validation_failed`), and rejects total upload over 20 MB (`413 file_too_large`); non-contract job error codes (`no_analysis`, `chat_not_found`, `message_not_found`) replaced with contract codes.
- **Dependencies:** C3 (post_message), C4 (job runner) — merged to develop. PR 1 (`fix/chat/issue-129-notifications`) is open but not merged; this branch is cut from `origin/develop` so it stays independent.

## Scope Declaration
- `backend/app/features/chat/routes.py` — `post_message`: text validation, follow-up analysis-exists check; `_save_files`: total file size check.
- `backend/app/features/chat/services/__init__.py` — `MAX_FILE_SIZE` 25→20 MB; add `MAX_TOTAL_SIZE` + `validate_total_size`; replace `chat_not_found`/`message_not_found`→`internal`, `no_analysis`→`validation_failed` in job runner.
- `backend/tests/features/chat/routes/test_routes.py` — follow-up no-analysis→400, follow-up with analysis→202, blank text→400, text>4000→400, total size>20MB→413.
- `backend/tests/features/chat/files/test_files.py` — `validate_total_size` over/under 20 MB.
- `backend/tests/features/chat/test_job_runner.py` — `no_analysis`→`validation_failed`.
- `docs/tasks/fix/chat/fix-chat-issue-129-followup-limits.md` — this file.

## Out of scope
- `backend/worker.py` (`worker_error`→`internal` and delete/document): protected path, not in `amr0khaled`'s lane (`backend/app/features/chat/**`). Proposed only, not applied (see Shared-code proposals).

## Tests to Write First
- [x] `test_post_message_follow_up_no_analysis` — changed to expect `400 validation_failed`, no job created.
- [x] `test_post_message_blank_text_400` — whitespace-only text → `400 validation_failed`.
- [x] `test_post_message_text_over_4000_400` — `len(text) > 4000` → `400 validation_failed`.
- [x] `test_post_message_total_file_size_over_20mb_413` — two files totaling >20 MB → `413 file_too_large`.
- [x] `test_validate_total_size_under_20mb_ok` / `over_20mb_413` in `test_files.py`.
- [x] `test_run_job_follow_up_no_analysis` — expects `job.error_code == "validation_failed"`.
- (Note: follow-up-with-analysis success already covered by existing `test_post_message_follow_up`.)

## Steps / TODO
Each step ends with: analyze + tests, tick here, commit, push.
- [x] 1. Write/update tests first (test_routes.py, test_files.py, test_job_runner.py).
- [x] 2. Implement code (routes.py, services/__init__.py).
- [x] 3. Run `pytest backend/`; 198 passed, 211 skipped; only pre-existing PDF/pypdf collection errors, unrelated.
- [x] 4. `dart format` N/A (backend only); commit, push, open PR.
- [x] Final: definition of done (AGENTS.md section 11) — chat tests pass, lane respected, worker.py proposed not edited.

## Shared-code proposals
Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

### Proposal: `backend/worker.py` — replace `worker_error` with `internal` and document/delete unused file
- File: `backend/worker.py`, line 48
- Why: `worker_error` is not a contract code (`docs/api-contract.md`, Errors: 500 `internal`). Job failures surface via SSE as `job.error_code or "internal"`.
- Note: `backend/worker.py` is outside `amr0khaled`'s lane (`backend/app/features/chat/**`); not owned by any dev in `docs/team-plan.md`.
```diff
-                     JobRunner.update_job_status(job_id, "failed", "worker_error")
+                     JobRunner.update_job_status(job_id, "failed", "internal")
```
- Separately (PR 3 / item 6): delete `backend/worker.py` (unused by Render setup) or document it as unused.

## Observed issues (not fixed)
- `backend/worker.py` is unowned/protected; its `worker_error` code and deletion are proposals only.

## Progress log
- 2026-12-21: branch `fix/chat/issue-129-followup-limits` cut from `origin/develop`; task file created.
- 2026-12-21: tests written + code implemented; `pytest backend/` 198 passed, 211 skipped; committing and pushing PR 2.
