# Task: Fix chat scan limit counting (#59)

- **Branch:** `fix/chat/scan-limit-counting`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Analyses count a monthly scan via `check_and_count(user_id, "scan")` before the job is queued, so `usage.scans` is incremented and `403 plan_limit_reached` is returned when the limit is used up.
- **Dependencies:** C2 (GeminiService), C3 (auth), C4 (job runner/worker) — all merged to develop.

## Scope Declaration
- `backend/app/features/chat/routes.py` — call `check_and_count(user_id, "scan")` before `_save_files` in both `POST /v1/chats` and `POST /v1/chats/{chat_id}/messages` when `kind == "analysis"`
- `backend/app/features/chat/services/notification_service.py` — remove `check_and_count` placeholder (real impl in `app.features.me.services.limits`)
- `backend/tests/features/chat/routes/test_routes.py` — scan counted on analysis, 403 on limit, follow-up doesn't count, message-with-files limit test
- `docs/tasks/fix/chat/scan-limit-counting.md` — this file

## Verification Details
- `pytest` in `backend/` (non-PDF): all pass, DB tests skipped (no `TEST_DATABASE_URL`).
- PDF test failures are pre-existing (missing `uharfbuzz` package, unrelated).
- Scan counted inside request transaction before job queued; on 403, no job created, uncommitted rows rolled back at teardown.
- Follow-ups (no files) do not call `check_and_count`.

## Tests to Write First
- [x] `test_create_chat_counts_scan` — `check_and_count` called with `"scan"` on analysis
- [x] `test_create_chat_scan_limit_reached_403` — 403, no job, analyze_contract not called
- [x] `test_post_message_follow_up_does_not_count_scan` — follow-up doesn't call `check_and_count`
- [x] `test_post_message_analysis_scan_limit_reached_403` — message with files hits limit, no job

## Status
- Branch `fix/chat/scan-limit-counting` created from `develop`.
- Implementation complete: `check_and_count` called before `_save_files`; placeholder removed; tests added.
- Verification: `pytest` → 126 passed, 48 skipped (non-PDF).

## Next
1. Commit, push, open PR for review/merge into `develop`.
2. Address review feedback (unused import, missing message-with-files limit test, fixture usage, task file, PR description).
