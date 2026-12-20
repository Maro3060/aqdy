# Task: Retry follow-up on 503, timeout, or empty answer (#97)

- **Branch:** `fix/chat/follow-up-retry` (stacked on #108 `fix/chat/rate-limited-error`)
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Retry `GeminiService.follow_up` once (2 attempts total) strictly on HTTP `503`, timeout (`httpx.TimeoutException`, `TimeoutError`), or empty/whitespace-only `response.text`. Never retry `429` or other errors. Fail with `ValueError("Empty response")` if still empty after retry so no blank assistant message is saved.

## Scope Declaration
- `backend/app/features/chat/gemini_service.py` — import `httpx`, add `_is_retryable_follow_up_error`, retry loop in `follow_up`, safe logging (attempt + error type / status code only).
- `backend/tests/features/chat/test_gemini_service.py` — update `test_follow_up_returns_empty_on_no_text`; add tests for 503 retry/success, timeout retry/success, double 503, 429 no retry, non-503 no retry, empty once then success, safe logging.
- `backend/tests/features/chat/test_job_runner.py` — tests verifying empty answer exception saves no assistant message (`ai_failed`) and double 503 marks job `ai_failed` with safe logging.
- `docs/tasks/fix-chat-follow-up-retry.md` — this file.

## Tests to Write First
- [x] `test_follow_up_returns_empty_on_no_text` (updated: retries once, raises `ValueError`)
- [x] `test_follow_up_retries_once_on_503_then_succeeds`
- [x] `test_follow_up_retries_once_on_timeout_then_succeeds`
- [x] `test_follow_up_raises_after_two_503s`
- [x] `test_follow_up_does_not_retry_429`
- [x] `test_follow_up_does_not_retry_other_errors`
- [x] `test_follow_up_retries_once_on_empty_or_whitespace`
- [x] `test_run_follow_up_empty_response_does_not_save_message`
- [x] `test_run_follow_up_503_marks_ai_failed_and_logs_safely`

## Steps / TODO
- [x] 1. Write tests first in `test_gemini_service.py` and `test_job_runner.py`
- [x] 2. Implement retry loop + `_is_retryable_follow_up_error` in `gemini_service.py`
- [x] 3. Run `pytest tests/features/chat tests/core -q` (154 passed, 8 skipped)
- [x] 4. Commit, push `fix/chat/follow-up-retry`, open PR targeting `develop` (`Fixes #97`)

## Progress log
- 2026-12-20: Branched `fix/chat/follow-up-retry` from `fix/chat/rate-limited-error` (`93c2675`).
- 2026-12-20: Verified `httpx` 0.28.1 installed in `backend/.venv`. Added TDD tests (5 failed before impl), implemented `_is_retryable_follow_up_error` and single retry in `GeminiService.follow_up`. `pytest tests/features/chat tests/core -q` → 154 passed, 8 skipped.
