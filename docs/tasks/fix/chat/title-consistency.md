# Task: consistent chat title across Chat API, Reminders and History

- **Branch:** `fix/chat/title-consistency`
- **Feature:** `chat` / `history` (cross-lane follow-up requested by the dev)
- **Dev:** 8asmalaHesham
- **Goal:** Keep the chat title in one source of truth: new chats start with `chats.title = NULL`, a
  successful analysis sets it from `contract_title` (trimmed, max 300 characters) in the same transaction as
  the analysis, a failed analysis leaves it unchanged, and Chat API, Reminders and History all return that
  same `Chat.title`. Legacy `"New Chat"` rows with no analysis `contract_title` are cleared to `NULL`.

## Scope declaration

Files created/edited:

- `backend/app/features/history/routes.py` — `GET /v1/chats` selects `Chat.title` and returns it as `title`.
- `backend/migrations/versions/d4e6f8a1b203_clear_legacy_new_chat_titles.py` — clears remaining legacy
  `chats.title = 'New Chat'` rows that have no analysis with a non-blank `contract_title`.
- `backend/tests/features/history/test_history_routes.py` — title comes from `Chat.title` even when it
  differs from the latest analysis `contract_title`; History/Chat/Reminders return the same title.
- `backend/tests/features/chat/test_job_runner.py` — failed analysis leaves both a null and an existing
  title unchanged.
- `backend/tests/core/test_migrations.py` — offline SQL includes the legacy-title cleanup.
- `docs/api-contract.md` — documents the single chat-title source and update rules.
- `docs/tasks/fix-chat-chat-title.md`, `docs/tasks/feature/reminders/refresh-on-due.md` — follow-up notes.
- `docs/tasks/fix/chat/title-consistency.md` — this task file.

Out of scope: Flutter code and l10n; the earlier chat-title implementation (already merged in PR #115).

## Tests to write first

- [x] History list returns `Chat.title` even when it differs from the latest analysis `contract_title`.
- [x] History list returns `title: null` for a new chat with no analysis.
- [x] History, Chat API and Reminders return the same `chat_title` / `title` value.
- [x] Failed analysis leaves an existing chat title unchanged.
- [x] Offline migration SQL includes the legacy `"New Chat"` cleanup.

## Steps / TODO

- [x] 1. Add failing History/Chat/Reminders title tests and extend the failed-analysis title test.
- [x] 2. Return `Chat.title` from `GET /v1/chats` and add the legacy-title cleanup migration.
- [x] 3. Update `docs/api-contract.md` and task docs.
- [x] 4. Run targeted backend tests, full backend `pytest`, and `alembic heads`.
- [ ] Final: definition of done (AGENTS.md section 11); commit/push pending the dev's branch handling
  (the working tree already had unrelated uncommitted and staged changes).

## Shared-code proposals

_None._ The requested cross-lane files were edited directly by the dev's instruction.

## Observed issues (not fixed)

- The working tree already contained unrelated staged/unstaged changes on
  `feature/reminders/refresh-on-due`; this task did not revert or commit them.

## Progress log

- 2026-12-22: Confirmed PR #115 already creates chats with `title=None`, sets `chat.title` from a non-blank
  `contract_title` after successful analysis (trimmed, max 300), and keeps it unchanged on failure. Added
  the remaining consistency fix: History returns `Chat.title`, plus a migration for legacy untitled rows.
- 2026-12-22: Targeted backend tests with `TEST_DATABASE_URL` (local PostgreSQL `aqdy_test`):
  `tests/features/history/test_history_routes.py tests/features/chat/test_job_runner.py` → 68 passed;
  `tests/core/test_migrations.py` → 3 passed. Full backend `pytest -q` → 444 passed; `alembic heads` →
  `d4e6f8a1b203 (head)`.
