# Task: Set chat title from analysis `contract_title` (#98)

- **Branch:** `fix/chat/chat-title` (stacked on #114 `fix/chat/follow-up-retry`)
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Create new chats with `title=None`, set `chat.title` from `contract_title` (stripped, max 300 chars) in the same commit as the `Analysis` row (replacing `None` or `"New Chat"`), update title on later analyses, leave title unchanged on failure, and backfill existing `"New Chat"` / `NULL` rows via Alembic migration.

## Scope Declaration
- `backend/app/features/chat/routes.py` — `Chat(user_id=user_id)` instead of `title="New Chat"`.
- `backend/app/features/chat/services/__init__.py` — set `chat.title = title.strip()[:300]` in `_run_analysis` before `db.commit()` when `contract_title` is a non-blank string.
- `backend/migrations/versions/c8f1e3a4b902_backfill_chat_titles.py` — Alembic data migration (`down_revision = "b7e4d2c9f013"`) updating chats with `title = 'New Chat'` or `NULL` from their latest analysis `contract_title` (trimmed, truncated to 300 chars).
- `backend/tests/features/chat/routes/test_routes.py` — assert `POST /v1/chats` creates `Chat` with `title=None`.
- `backend/tests/features/chat/test_job_runner.py` — tests for setting title, replacing `"New Chat"`, truncating >300 chars, ignoring blank/non-string, leaving unchanged on failure, updating on later analysis.
- `backend/tests/features/chat/routes/test_job_flow_db.py` — DB flow tests confirming `chat.title` is `"Lease"` after analysis completes and `None` when analysis fails.
- `docs/tasks/fix-chat-chat-title.md` — this file.

## Tests to Write First
- [x] `test_create_chat_starts_with_null_title`
- [x] `test_run_analysis_sets_and_replaces_chat_title`
- [x] `test_run_analysis_truncates_long_chat_title`
- [x] `test_run_analysis_ignores_blank_or_non_string_title`
- [x] `test_run_analysis_failure_leaves_chat_title_unchanged`
- [x] `test_run_analysis_later_analysis_updates_chat_title`
- [x] DB assertions in `test_job_flow_db.py` (`chat.title == "Lease"` on complete, `None` on fail)

## Steps / TODO
- [x] 1. Write tests first in `test_routes.py`, `test_job_runner.py`, and `test_job_flow_db.py`
- [x] 2. Update `routes.py` and `services/__init__.py`
- [x] 3. Add Alembic backfill migration `c8f1e3a4b902_backfill_chat_titles.py`
- [x] 4. Run `pytest tests/features/chat tests/core -q` (160 passed, 8 skipped) and `alembic heads` (`c8f1e3a4b902 (head)`)
- [x] 5. Commit, push `fix/chat/chat-title`, open PR targeting `develop` (`Fixes #98`)

## Progress log
- 2026-12-20: Branched `fix/chat/chat-title` from `fix/chat/follow-up-retry` (`791cd90`). Confirmed Alembic head on `origin/develop` is `b7e4d2c9f013`.
- 2026-12-20: Added TDD tests (4 unit tests failed before impl + 2 DB assertions), changed `routes.py` to `Chat(user_id=user_id)`, updated `chat.title` in `_run_analysis` before `db.commit()`, added migration `c8f1e3a4b902_backfill_chat_titles.py`. `pytest tests/features/chat tests/core -q` → 160 passed, 8 skipped; `python -m alembic heads` → `c8f1e3a4b902 (head)`.

## Follow-up: consistent title across Chat API, Reminders and History
- `GET /v1/chats` now returns `Chat.title` instead of the latest analysis JSON's `contract_title`, so
  History matches `GET /v1/chats/{chat_id}` and Reminders' `chat_title`. See
  `docs/tasks/fix/chat/title-consistency.md`.
- Migration `d4e6f8a1b203_clear_legacy_new_chat_titles.py` clears remaining legacy `"New Chat"` titles with
  no analysis `contract_title` to `NULL`.
