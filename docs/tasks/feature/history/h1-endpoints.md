# Task: H1 history endpoints

- **Branch:** `feature/history/h1-endpoints`
- **Feature:** `history`
- **Dev:** nesmaelsayed393
- **Goal:** Add authenticated `GET /v1/chats` (search, risk/type filters, dates, cursor paging) and
  `DELETE /v1/chats/{chat_id}` (cascade delete) in the backend, matching `docs/api-contract.md`.

## Open decisions (block tests and implementation)

Do not guess these contract details. H1 stays in planning until owners answer:

- [ ] **D1** — `from`/`to` filter `chats.updated_at` or `chats.created_at`? Inclusive boundaries? How are date-only values interpreted in UTC? (hh11909 + amr0khaled)
- [ ] **D2** — Does `q` search only the chat's latest analysis, or every analysis belonging to the chat? (hh11909 + amr0khaled)
- [ ] **D3** — Does `limit > 50` return `400 validation_failed` or clamp to 50? Confirm malformed/zero/negative limits. (hh11909)
- [ ] **D4** — Cursor reuse after changing `q`, `risk`, `type`, or dates: reject old cursor with `400` or another behavior? (hh11909)
- [ ] **D5** — Do `risk` and `type` filters examine only the latest analysis or any historical analysis? (hh11909 + amr0khaled)
- [ ] Confirm invalid `risk`, `type`, date, and cursor values return `400 validation_failed` (not silently ignored).

Suggested defaults for discussion are in the handoff plan / `needed.md`.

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

Provisional list — exact assertions for filters/cursors wait on D1–D5.

- [ ] `GET /v1/chats` requires auth (`401 unauthorized` without token).
- [ ] Returns only the caller's chats, newest first, with `chat_id`, latest-analysis `title`, `risk_level`,
  `contract_type` (null before first analysis / when latest analysis is not ready), and `updated_at`.
- [ ] `q` search behavior (pending D2) and `risk`/`type` filters (pending D5), including repeatable filters.
- [ ] `from`/`to` date filtering and UTC boundaries (pending D1).
- [ ] `limit` default 20, max 50 handling (pending D3), `cursor` paging and `next_cursor`; last page has
  `next_cursor: null`.
- [ ] Invalid filter/limit/date/cursor values return `400 validation_failed`; cursor reused with changed
  filters follows D4.
- [ ] `DELETE /v1/chats/{chat_id}` returns `204` and cascades messages, analyses, reminders, and notifications;
  unknown/foreign chat returns `404 not_found`; auth required.

## Steps / TODO

Each step ends with: backend `pytest`, tick here, commit, push.

- [x] 0. Create branch and draft plan/task file (blocked on D1–D5 before step 2).
- [ ] 1. Resolve D1–D5 (and validation error behavior) with hh11909 + amr0khaled; update this plan.
- [ ] 2. Write failing tests for `GET /v1/chats` and `DELETE /v1/chats/{chat_id}`; confirm they fail for
  the right reason (missing endpoints/behavior).
- [ ] 3. Implement `GET /v1/chats` (auth, own chats, latest analysis fields, filters, cursor paging, validation).
- [ ] 4. Implement `DELETE /v1/chats/{chat_id}` (auth, ownership, `204`, cascades, `404`).
- [ ] Final: definition of done (AGENTS.md section 11), backend `pytest` passes.

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- `backend/tests` `db`-fixture tests need `TEST_DATABASE_URL`; verify locally before relying on DB-backed
  history tests. Without it they skip.
- `backend/app/features/chat/services/notification_service.py` still has placeholder `send_to_user` /
  `add_notification`; not part of H1.

## Progress log

- 2026-12-18: Created branch `feature/history/h1-endpoints` from `develop` (`5b50921`) and drafted this
  plan. H1 tests/implementation remain blocked on D1–D5.
