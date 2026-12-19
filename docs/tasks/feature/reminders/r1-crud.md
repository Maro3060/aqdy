# Task: R1 — `/v1/reminders` CRUD endpoints

- **Branch:** `feature/reminders/r1-crud`
- **Feature:** `reminders`
- **Dev:** `8asmalaHesham`
- **Goal:** Implement the `/v1/reminders` CRUD backend endpoints (`GET` upcoming/past with cursor pagination, `POST`, `PATCH`, `DELETE`) matching `docs/api-contract.md`, backed by tests written first and `services/` business logic.

## Scope declaration

Files I expect to create/edit (must all be inside `backend/app/features/reminders/`, `backend/tests/features/reminders/`, or this file):

- `backend/app/features/reminders/__init__.py` (import `bp` from `routes.py`; `create_app()` auto-registers the blueprint)
- `backend/app/features/reminders/routes.py` (thin route handlers with `@require_auth`; defines `bp = Blueprint("reminders", __name__, url_prefix="/v1/reminders")`)
- `backend/app/features/reminders/services/__init__.py`
- `backend/app/features/reminders/services/reminders.py` (validation, cursor pagination, UTC formatting, CRUD queries using `app.core.db.session`)
- `backend/tests/features/reminders/test_reminders_routes.py` (endpoint/auth/validation/pagination/CRUD tests)
- `docs/tasks/feature/reminders/r1-crud.md`

Out of scope (explicitly not touching):

- `backend/app/features/reminders/models.py` (already exists from B1; no schema changes or Alembic migration expected)
- `POST /internal/reminders/dispatch` (R2)
- Flutter `lib/features/reminders/**` and switching R3 from `FakeRemindersDataSource` to real `/v1/reminders` (separate integration PR)
- External scheduler (R4)
- Protected shared paths (`backend/app/__init__.py`, `backend/app/core/**`, `backend/tests/conftest.py`, `docs/api-contract.md`, `backend/.env.example`)

## UI reference

None (backend-only task).

## API contract summary (`docs/api-contract.md`, Reminders)

- All endpoints require `Authorization: Bearer <Firebase ID token>` (`@require_auth` -> `401 unauthorized`).
- Reminder JSON shape:
  `{"reminder_id", "name", "chat_id", "chat_title", "remind_at", "sent", "created_at"}` (ISO 8601 UTC ending in `Z`, UUID strings, `chat_title` from `chats.title` or `null`).
- `GET /v1/reminders`: query `status=upcoming|past` (default `upcoming`: `sent = false`, soonest first; `past`: `sent = true`, newest first), `limit` (default 20, max 50), `cursor`; returns `{"items": [...], "next_cursor": ... | null}`.
- `POST /v1/reminders`: body `{"name", "chat_id", "remind_at"}` -> `201` reminder. `name`: 1-100 chars; `remind_at`: valid UTC/tz-aware ISO 8601 timestamp strictly in the future (`400 validation_failed`); missing or other user's `chat_id` -> `404 not_found`.
- `PATCH /v1/reminders/{reminder_id}`: body with any of `name`, `remind_at` (same validation rules) -> `200` reminder. Changing `remind_at` of a `sent=true` reminder resets `sent=false` (upcoming again). Missing or other user's reminder -> `404 not_found`.
- `DELETE /v1/reminders/{reminder_id}` -> `204`. Missing or other user's reminder -> `404 not_found`.

## Tests to write first

- [x] Auth required on `GET`, `POST`, `PATCH`, `DELETE` (`401 unauthorized` without valid token)
- [x] `POST /v1/reminders` creates reminder and returns `201` with contract shape including `chat_title` (and `null` when chat has no title)
- [x] `POST /v1/reminders` rejects invalid body: missing fields, empty or >100 char `name`, invalid UUID, naive/invalid/past `remind_at` (`400 validation_failed`)
- [x] `POST /v1/reminders` returns `404 not_found` for nonexistent `chat_id` or another user's `chat_id`
- [x] `GET /v1/reminders` defaults to `upcoming` (`sent=false`, soonest first) and supports `status=past` (`sent=true`, newest first)
- [x] `GET /v1/reminders` rejects invalid `status`, `limit`, or malformed `cursor` (`400 validation_failed`)
- [x] `GET /v1/reminders` scopes results to the authenticated user and paginates with `limit` and `cursor` / `next_cursor` (tie-breaker by `id`)
- [x] `PATCH /v1/reminders/{reminder_id}` updates `name` and/or `remind_at`, validates fields (`400`), returns `404` for nonexistent/other user's reminder
- [x] `PATCH /v1/reminders/{reminder_id}` changing `remind_at` on a sent reminder flips `sent` back to `false` (moves back to `upcoming`)
- [x] `PATCH /v1/reminders/{reminder_id}` updating only `name` on a sent reminder leaves `sent=true`
- [x] `DELETE /v1/reminders/{reminder_id}` returns `204` and deletes the row; returns `404` for nonexistent/other user's reminder
- [x] No logging of reminder names or sensitive data

## Steps / TODO

Each step ends with: checks (`pytest` inside `backend/`), tick here, commit, push.

- [x] 1. Confirm `backend/.env` is ignored, create `feature/reminders/r1-crud` from latest `origin/develop`, check/set up `backend/.venv`, and create this task doc.
- [x] 2. Write failing tests first in `backend/tests/features/reminders/test_reminders_routes.py` and confirm they fail for the right reason.
- [x] 3. Implement `services/reminders.py` (validation, serialization, cursor pagination, CRUD operations), the Blueprint (`url_prefix="/v1/reminders"`) and thin routes in `routes.py`, and re-export `bp` from `__init__.py`.
- [x] 4. Run `pytest` in `backend/` (verify unit/validation tests pass and `db`-fixture tests pass if `TEST_DATABASE_URL` is configured, otherwise note skipped), tick items, commit, and push.
- [x] Final: definition of done (`AGENTS.md` section 11).

## Definition of done

- [x] All changes are inside the reminders lane (`backend/app/features/reminders/**`, `backend/tests/features/reminders/**`, `docs/tasks/feature/reminders/r1-crud.md`).
- [x] Tests written first; all four endpoints, auth, validation, pagination and CRUD paths covered.
- [x] Backend: reminders `pytest` passes (`65 passed` for `test_reminders_routes.py` with a temporary Postgres `TEST_DATABASE_URL`; `8 passed, 57 skipped` without it). The full `backend/` suite still has 5 unrelated `chat` failures, noted under Observed issues.
- [x] Endpoints match `docs/api-contract.md` (paths, fields, error codes, pagination).
- [x] EN/AR strings and UI checks: not applicable (backend-only task).
- [x] TODO checklist fully ticked; all steps committed and pushed to `feature/reminders/r1-crud`.
- [x] Shared-code proposals: none.
- [x] No PR opened (the dev did not ask); never merged.

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

_None yet._

## Observed issues (not fixed)

Problems noticed outside the task scope. Reported, not touched.

- `TEST_DATABASE_URL` is not set yet, so the 57 `db`-fixture tests in `test_reminders_routes.py` are skipped locally (per `backend/tests/conftest.py` and `docs/agents/backend.md`). The `65 passed` run for this file used a temporary local Postgres test database, dropped afterwards.
- Full `backend/` suite: 5 pre-existing failures in `backend/tests/features/chat/test_job_runner.py` (`app.features.chat.services` has no `GeminiService`), outside the reminders lane and not touched by this task.
- Earlier untracked `backend/app/env` was moved by the dev to `backend/.env` (now ignored via `backend/.gitignore:4:.env`).
- Previously reported dirty files (`.metadata`, `analysis_options.yaml`, `lib/app.dart`, `pubspec.lock`, `devtools_options.yaml`, `web/`, `lib/features/reminders/preview_reminders_main.dart`) were no longer present in `git status` at the start of Step 1.

## Progress log

- 2026-12-19: Step 1 completed — confirmed `backend/.env` matches `.gitignore:50:.env*`, created `feature/reminders/r1-crud` from `origin/develop` (`4a7996d`), created `backend/.venv` (Python 3.13.7), and wrote this task plan. Stopped before writing any tests or code.
- 2026-12-19: Step 2 completed — wrote `backend/tests/features/reminders/test_reminders_routes.py` covering auth, `POST`, `GET` (upcoming/past + cursor pagination with ties), `PATCH` (resend logic), `DELETE`, and chat cascade. Ran `pytest tests/features/reminders/ -q`: `8 failed, 54 skipped` (8 auth tests failed with `404 == 401`; 54 `db`-fixture tests skipped because `TEST_DATABASE_URL` is unset). Stopped before implementing routes or services.
- 2026-12-19: Step 3 completed — implemented `backend/app/features/reminders/services/__init__.py`, `backend/app/features/reminders/services/reminders.py`, `backend/app/features/reminders/routes.py`, and exposed `bp` in `backend/app/features/reminders/__init__.py`. Ran `.\.venv\Scripts\python.exe -m pytest tests/features/reminders/ -q` from `backend/`: `8 passed, 54 skipped in 2.03s` (8 auth tests passed; 54 `db`-fixture tests skipped because `TEST_DATABASE_URL` is not set). Not committed or pushed yet.
- 2026-12-19: Added missing limit tests `test_get_defaults_to_limit_20` and `test_get_accepts_max_limit_50` to `backend/tests/features/reminders/test_reminders_routes.py`; ticked the no-logging checklist item. Ran `.\.venv\Scripts\python.exe -m pytest tests/features/reminders/ -q` from `backend/`: `8 passed, 56 skipped in 1.15s` (8 auth tests passed; 56 `db`-fixture tests skipped because `TEST_DATABASE_URL` is not set). Not committed or pushed yet.
- 2026-12-19: Hardened cursor pagination with explicit `(remind_at, id)` predicates and updated tests to seed plain UUIDs, URL-encode cursor query parameters, and assert stored rows through a fresh session. Ran `pytest tests/features/reminders/ -q` from `backend/`: `64 passed` on a temporary local Postgres test database (dropped afterwards); `8 passed, 56 skipped` when `TEST_DATABASE_URL` is unset. Full `backend/` suite: 5 unrelated failures in `tests/features/chat/test_job_runner.py` (missing `GeminiService`), outside the reminders lane.
- 2026-12-19: Step 4 and definition of done completed; staged only the six R1 files, committed with Conventional Commits, and pushed `feature/reminders/r1-crud` without merging.
- 2026-12-19: Review fix (pending commit on `feature/reminders/r1-crud`) — added `test_reminders_do_not_log_names_or_chat_titles` to `backend/tests/features/reminders/test_reminders_routes.py` (captures DEBUG+ logs across POST/GET/PATCH/DELETE and asserts reminder name/chat title do not appear), and corrected this doc's Blueprint path and file scope. Verification: reminders `pytest` with temporary local Postgres `83 passed` (`test_reminders_routes.py`: 65; R2 dispatch file: 18; DB dropped afterwards); without `TEST_DATABASE_URL`, this file `8 passed, 57 skipped` and whole reminders suite `13 passed, 70 skipped`. Not committed or pushed yet.
