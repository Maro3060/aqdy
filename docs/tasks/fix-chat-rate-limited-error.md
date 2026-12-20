# Task: Report Gemini 429 errors as `rate_limited` without retry (#96)

- **Branch:** `fix/chat/rate-limited-error` (stacked on #107 `fix/chat/wire-real-notifications`)
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Treat Gemini `APIError` with HTTP status 429 as `rate_limited` without retrying, and log only job id, error type, and HTTP status code (never message text or AI output).

## Scope Declaration
- `backend/app/features/chat/gemini_service.py` — add `is_rate_limited(exc)` helper; skip retry in `_call_gemini_with_retry` when 429.
- `backend/app/features/chat/services/__init__.py` — add `_gemini_error_code(exc)` returning `"rate_limited"` on 429 else `"ai_failed"`; add safe error logging in `_run_analysis` and `_run_follow_up`.
- `backend/tests/features/chat/test_gemini_service.py` — test 429 makes 1 call and raises.
- `backend/tests/features/chat/test_job_runner.py` — test 429 saves `rate_limited` in both `_run_analysis` and `_run_follow_up`, non-429 saves `ai_failed`, logs contain id + type/code only.
- `docs/tasks/fix-chat-rate-limited-error.md` — this file.

## Tests to Write First
- [x] `test_analyze_contract_429_does_not_retry`
- [x] `test_run_analysis_429_sets_rate_limited_and_logs_safely`
- [x] `test_run_follow_up_429_sets_rate_limited_and_logs_safely`

## Steps / TODO
- [x] 1. Write tests first in `test_gemini_service.py` and `test_job_runner.py`
- [x] 2. Add `is_rate_limited` and skip retry on 429 in `gemini_service.py`
- [x] 3. Add `_gemini_error_code` and safe logging in `services/__init__.py`
- [x] 4. Run `pytest tests/features/chat tests/core -q` (146 passed, 8 skipped)
- [x] 5. Commit, push `fix/chat/rate-limited-error`, open PR targeting `develop` (`Fixes #96`)

## Progress log
- 2026-12-20: Branched `fix/chat/rate-limited-error` from `fix/chat/wire-real-notifications` (`aa62e99`).
- 2026-12-20: Added TDD tests (3 failed before impl), `is_rate_limited` + immediate re-raise in `_call_gemini_with_retry`, `_gemini_error_code` + safe logging in `_run_analysis` and `_run_follow_up`. `pytest tests/features/chat tests/core -q` → 146 passed, 8 skipped.
