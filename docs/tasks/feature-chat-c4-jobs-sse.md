# Task: C4 Job Runner + Background Worker

- **Branch:** `feature/chat/c4-jobs-sse`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Background Render worker that polls queued `Job` rows and calls `JobRunner.run_job` to execute analysis and follow-up jobs out-of-band. HTTP endpoints return `202` immediately; the worker handles Gemini calls, result storage, and job status transitions.
- **Dependencies:** C2 (GeminiService), C3 (auth for `g.user_id`) — both pending on develop.
- **External (mocked until owner merges):** `add_notification` + `send_to_user` from nesmaelsayed393 (N1) — already mocked in `notification_service.py`.

## What Already Exists (on develop)
- `Job` model in `models.py` (chats, messages, analyses, jobs tables)
- `JobRunner.create_job`, `JobRunner.update_job_status` in `services/__init__.py`
- `GET /v1/jobs/{job_id}/events` SSE endpoint in `routes.py`
- `add_notification` + `send_to_user` mocks in `services/notification_service.py`

## What C4 Adds
1. **`JobRunner.run_job(job_id, gemini_service)`** — synchronous job executor:
   - `kind == "follow_up"`: loads latest `Analysis` + recent `Message` history, calls `GeminiService.follow_up`, saves assistant `Message`, marks job `completed`/`failed` (`ai_failed`)
   - `kind == "analysis"`: calls `GeminiService.analyze_contract`, stores `Analysis` row, saves assistant `Message`, marks job `completed`/`failed` (`ai_failed`)
2. **`file_paths` column on `Job` model** — comma-separated temp file paths; worker cleans them up after the job ends
3. **Alembic migration** `a1b2c3d4e5f6` — adds `file_paths` to `jobs` table
4. **`backend/worker.py`** — Render worker entry point: poll loop, `run_job` call, error handling
5. **Temp file cleanup** — `FilesService.cleanup_file` called when job ends

## Files Changed
- `backend/app/features/chat/models.py` — added `file_paths` column to `Job`
- `backend/app/features/chat/services/__init__.py` — added `run_job`, `_run_analysis`, `_run_follow_up`, `_cleanup_files`; `create_job` accepts `file_paths`
- `backend/app/features/chat/routes.py` — pass `file_paths` to `create_job` (no inline `run_job`; worker owns execution)
- `backend/migrations/versions/a1b2c3d4e5f6_add_file_paths_to_jobs.py` — new migration
- `backend/worker.py` — new Render worker
- `backend/tests/features/chat/test_job_runner.py` — follow-up/analysis/run_job tests with mocked `db`
- `backend/tests/features/chat/routes/test_routes.py` — assert jobs are `queued` (not executed inline)
- `docs/tasks/feature-chat-c4-jobs-sse.md` — task status updated

## Tests to Write First
- [x] `JobRunner.run_job` follow-up: mocked Gemini, analysis exists → assistant message saved, job completed
- [x] `JobRunner.run_job` follow-up: no analysis → job failed `ai_failed`, no Gemini call
- [x] `JobRunner.run_job` analysis: mocked Gemini, files exist → Analysis row saved, job completed
- [x] `JobRunner.run_job` analysis: no files → `analyze_contract([], text)`, job completed
- [x] `JobRunner.run_job` analysis: Gemini fails → job failed `ai_failed`, nothing stored
- [x] `test_job_runner_fallback`: mocked `db.get` returns None, in-memory fallback works
- [x] Route tests: follow-up/analysis POST returns `202` with job `queued` (not executed inline)

## Verification Details
- `pytest` in `backend/` → 90 passed, 46 skipped, no `TEST_DATABASE_URL` set.
- `JobRunner.run_job` executes follow-up and analysis jobs synchronously (called by worker).
- Temp files cleaned up after job ends (never stored).
- Job status transitions: `queued` → `completed`/`failed` (`ai_failed`).
- Notifications sent on completion/failure via `add_notification` + `send_to_user` (mocks).

## Preconditions (out of C4 lane — note, don't touch)
- `app.core.auth.require_auth` (C3) — needed for `g.user_id` in job records
- `GeminiService.analyze_contract` and `follow_up` (C2) — exist
- `FilesService.validate_and_save_file` and `cleanup_file` (C1) — exist

## Status
- Branch `feature/chat/c4-jobs-sse` created from `develop` at `5b50921`.
- Implementation complete: `run_job`, `_run_analysis`, `_run_follow_up`, `worker.py`, migration, tests.
- Verification: `pytest` → 90 passed, 46 skipped.

## Next
1. Commit, push, open PR for review/merge into `develop`.
2. After C3 merges, C5 can rebase on top of C4 and remove its inline `run_job` call.
