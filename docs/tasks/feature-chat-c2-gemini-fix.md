# Task: Fix Gemini Service Issues (#32) and backend CI (#38)

- **Branch:** `feature/chat/c2-gemini-fix`
- **Feature:** `chat`
- **Dev:** amr0khaled

## Description
Resolve the issues found in the review of #14 (issue #32) and the backend CI failures reported in
issue #38.

## Checklist: issue #32
- [x] Lazy initialization for `GeminiService`.
- [x] Correct file attachment in `analyze_contract`: temp files saved by C1 are read from disk and
  passed inline as `types.Part.from_bytes` with the MIME detected from content. No Files API upload,
  so no remote copy is kept; deletion stays with the job runner.
- [x] Move validation inside retry loop (one retry on validation failure).
- [x] Fix `party_balance.favors` schema handling: schema allows `"balanced"` or an integer index;
  validator accepts an integer index within `parties` bounds.
- [x] Use `utf-8` for prompt files.
- [x] Read `prompt_version` from the `version:` line of `backend/prompts/analysis_system.md`.
- [x] Sanitize logs (log only ids and error codes, never AI response text).
- [x] Add meaningful unit tests: lazy client, file parts, retry on validation failure, prompt
  version from prompt file, logs free of AI output.

## Checklist: issue #38
- [x] Merge the duplicate `services.py` module into the `services/` package (`services/__init__.py`)
  so `FilesService`, `FileValidationError` and `JobRunner` import correctly after #33 merged.
- [x] Keep chat tests DB-free: patch `app.features.chat.services.db` alongside the routes session in
  route tests, and mock `db.get` in `test_job_runner_fallback`.
- [x] Remove the `sys.modules` stub for `gemini_service` from route tests; lazy init made it
  unnecessary and it polluted other test modules.

## Verification
- From `backend/`, with `GEMINI_API_KEY=fake-key` and no `TEST_DATABASE_URL`:
  `python -m pytest` -> all pass, DB tests skipped.

## Observed issues (not fixed here)
- Inline file payloads are bound by Gemini's request size limit (~20 MB total), while C1 allows up to
  10 files of 25 MB each. A combined-size check belongs to the chat feature owner.
- `chat/routes.py` still hardcodes `user_id = "test-user"` and serves SSE without Firebase token check
  (C3/C4 work).
