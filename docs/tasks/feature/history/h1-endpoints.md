# Task: H1 history endpoints

- **Branch:** `feature/history/h1-endpoints`
- **Feature:** `history`
- **Dev:** nesmaelsayed393
- **Goal:** Add authenticated `GET /v1/chats` (search, risk/type filters, dates, cursor paging) and
  `DELETE /v1/chats/{chat_id}` (cascade delete) in the backend, matching `docs/api-contract.md`.

## Decisions (answered 2026-12-19)

- [x] **D1** — `from`/`to` filter `chats.updated_at`. Treat them as inclusive UTC calendar days:
  `from >= 00:00:00Z` and `to < next day 00:00:00Z`.
- [x] **D2** — `q` searches the latest analysis only.
- [x] **D3** — `limit > 50` returns `400 validation_failed`; invalid, malformed, zero, and negative limits
  also return `400 validation_failed`.
- [x] **D4** — The cursor holds only the last item's position (`updated_at` and `chat_id`), not the filters.
  The client sends filters with every page and restarts from page one when filters change, so an old cursor
  is never rejected. A garbled cursor returns `400 validation_failed`.
- [x] **D5** — `risk` and `type` filters examine the latest analysis only.
- [x] Invalid `risk`, `type`, date, and cursor values return `400 validation_failed` (not silently ignored).

## Scope declaration

Files expected to create/edit (all inside the `history` lane):

- `backend/app/features/history/__init__.py` — expose `bp` Blueprint (`create_app()` registers it automatically)
- `backend/app/features/history/routes.py` — `GET /v1/chats`, `DELETE /v1/chats/{chat_id}`
- `backend/tests/features/history/test_history_routes.py` — route/query/cascade tests (unique filename across `tests/`)
- `docs/tasks/feature/history/h1-endpoints.md` — this task file

Out of scope (explicitly not touching): Flutter H2 drawer, `backend/app/core/**`, `backend/app/features/chat/**`,
`backend/app/features/notifications/**`, other features, migrations (existing FK `ondelete="CASCADE"` covers
deletes; add a migration only if a needed cascade is missing).

## UI reference

None (backend-only task).

## Tests to write first

- [x] `GET /v1/chats` requires auth (`401 unauthorized` without token).
- [x] Returns only the caller's chats, newest first, with `chat_id`, latest-analysis `title`, `risk_level`,
  `contract_type` (null before first analysis / when latest analysis is not ready), and `updated_at`.
- [x] `q` searches the latest analysis only (title, summary, clause quote/issue), case-insensitively.
- [x] `risk` and `type` filter the latest analysis only; both are repeatable (OR within each filter).
- [x] `from`/`to` filter `updated_at` as inclusive UTC calendar days (`to` excludes the next day).
- [x] `limit` defaults to 20, accepts 1–50, and returns `400 validation_failed` for >50, zero, negative,
  or malformed values.
- [x] `cursor` encodes only `(updated_at, chat_id)`, pages without duplicates/skips, and `next_cursor` is
  null on the last page; a changed filter set with an old cursor still works; a garbled cursor returns
  `400 validation_failed`.
- [x] Invalid `risk`, `type`, date, and cursor values return `400 validation_failed`.
- [x] `DELETE /v1/chats/{chat_id}` returns `204` and cascades messages, analyses, reminders, and notifications;
  unknown/foreign chat returns `404 not_found`; auth required.

## Steps / TODO

Each step ends with: backend `pytest`, tick here, commit, push.

- [x] 0. Create branch and draft plan/task file.
- [x] 1. Resolve D1–D5 (and validation error behavior); update this plan. Merged `develop` (`6d04a6c`)
  into the task branch.
- [x] 2. Write failing tests for `GET /v1/chats` and `DELETE /v1/chats/{chat_id}`; confirm they fail for
  the right reason (missing endpoints/behavior).
- [x] 3. Implement `GET /v1/chats` (auth, own chats, latest analysis fields, filters, cursor paging, validation).
- [x] 4. Implement `DELETE /v1/chats/{chat_id}` (auth, ownership, `204`, cascades, `404`).
- [x] Final: definition of done (AGENTS.md section 11), backend `pytest` passes.

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- `backend/tests` `db`-fixture tests need `TEST_DATABASE_URL`; verify locally before relying on DB-backed
  history tests. Without it they skip.
- `backend/app/features/chat/services/notification_service.py` still has placeholder `send_to_user` /
  `add_notification`; not part of H1.

## Progress log

- 2026-12-18: Created branch `feature/history/h1-endpoints` from `develop` (`5b50921`) and drafted this
  plan.
- 2026-12-19: D1–D5 answered; merged `develop` (`6d04a6c`) into the task branch.
- 2026-12-19: Implemented `GET /v1/chats` and `DELETE /v1/chats/{chat_id}` in `backend/app/features/history/routes.py`; 31 history route tests pass on a temporary PostgreSQL-compatible test DB (PGlite). Full backend suite: 235 passed, 1 environment-only failure (`test_two_concurrent_calls_with_one_use_left_only_one_passes` needs concurrent Postgres connections).
