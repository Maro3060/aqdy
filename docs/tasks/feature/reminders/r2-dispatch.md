# Task: R2 — `POST /internal/reminders/dispatch`

- **Branch:** `feature/reminders/r2-dispatch` (stacked on `feature/reminders/r1-crud`, see note below)
- **Feature:** `reminders`
- **Dev:** `8asmalaHesham`
- **Goal:** Implement `POST /internal/reminders/dispatch` so an outside scheduler with the secret header makes Flask find due reminders, send an FCM push per user (in the user's locale), add a `reminder_due` notification and mark each reminder `sent: true`, backed by tests written first.

> **Branch base note:** `feature/reminders/r1-crud` is pushed but not yet merged into `develop`. R2 extends the
> same `reminders` blueprint (`__init__.py` / `routes.py`) that R1 created, and `docs/team-plan.md` sets the merge
> order `R1 --> R2`. Branching from `develop` now would recreate those files and conflict at merge time, so R2 is
> stacked on `feature/reminders/r1-crud`. Rebase onto `develop` once R1 merges if needed.

## Scope declaration

Files I expect to create/edit (all inside `backend/app/features/reminders/**`,
`backend/tests/features/reminders/**`, this task file, plus the allowed new line in `backend/.env.example`):

- `backend/app/features/reminders/__init__.py` (drop the blueprint `url_prefix` so the same `bp` serves `/v1/reminders/*` and `/internal/reminders/dispatch`)
- `backend/app/features/reminders/routes.py` (full paths for the R1 routes; new thin `POST /internal/reminders/dispatch` with secret check)
- `backend/app/features/reminders/services/reminders.py` (unchanged unless needed; R1 logic reused as-is)
- `backend/app/features/reminders/services/dispatch.py` (due-reminder selection, atomic claim, notification + push per reminder, localized push copy)
- `backend/tests/features/reminders/test_reminders_dispatch.py` (secret, due selection, payload, mark sent, failure paths, idempotency)
- `backend/.env.example` (one new `REMINDERS_DISPATCH_SECRET` placeholder line; allowed for own feature)
- `docs/tasks/feature/reminders/r2-dispatch.md`

Out of scope (explicitly not touching):

- `backend/app/core/**` (including `config.py` — the secret is read from the environment directly in the reminders service, matching `chat/gemini_service.py`'s `GEMINI_API_KEY` precedent)
- `backend/app/features/notifications/**` (N1 owner's FCM service; callers mock its functions until it merges)
- `backend/app/features/reminders/models.py` and Alembic (no schema change; `reminders.sent`, `notifications.reminder_id`, `users.locale` already exist)
- R1 CRUD behavior/tests (server paths unchanged: `/v1/reminders` routes keep the same paths and responses)
- External scheduler (R4) and Flutter screens (R3)

## UI reference

None (backend-only task).

## Contract and design notes (`docs/api-contract.md`, `docs/architecture.md`)

- `POST /internal/reminders/dispatch`, not an app endpoint: no Firebase bearer token. Header `X-Dispatch-Secret` must equal the `REMINDERS_DISPATCH_SECRET` environment setting (constant-time compare). Missing/wrong/unconfigured secret -> `401 unauthorized` (fail closed).
- Due reminder: `sent = false` and `remind_at <= now` (UTC).
- Per due reminder, in this order:
  1. Atomically claim it (`UPDATE reminders SET sent = true WHERE id = ? AND sent = false`) and commit, so two overlapping scheduler calls cannot double-send.
  2. `add_notification(user_id, "reminder_due", str(chat_id), str(reminder_id))` -> `notification_id`.
  3. `send_to_user(user_id, {"type": "reminder_due", "chat_id": ..., "reminder_id": ..., "notification_id": ...}, {"title": ..., "body": ...})`.
  4. A failed notification/push logs only the reminder id and exception type (never reminder names or contract text) and does not undo the claim or block other reminders.
- Notification/push text is in the user's `locale` (`en` default, `ar`): EN title `Reminder`, body `Your reminder "{name}" is due.`; AR title `تذكير`, body `حان موعد تذكيرك "{name}".`
- Response `200 {"dispatched": <number of reminders claimed>}` (internal endpoint; count for scheduler logs).
- FCM functions are called from `app.features.notifications.services.fcm` signatures in `architecture.md`, wrapped in `reminders/services/notifications.py` with lazy imports so the feature loads before N1 merges; tests replace those two wrappers.

## Tests to write first

- [x] Missing, wrong, or unconfigured `X-Dispatch-Secret` -> `401 unauthorized`; no DB work / no FCM calls
- [x] No due reminders -> `200 {"dispatched": 0}`, no FCM calls
- [x] Due reminder (`sent=false`, `remind_at <= now`) -> notification type `reminder_due` + `reminder_id`, push data exact (`type`, `chat_id`, `reminder_id`, `notification_id`), push notification text from user's locale, reminder `sent=true` (fresh-session read)
- [x] Future, already-sent, and boundary (`remind_at > now`) reminders are not dispatched; a due already-sent reminder is not resent
- [x] Multiple users' due reminders are all dispatched; English and Arabic copy picked from `users.locale` (null -> English)
- [x] Handler does not require a Firebase bearer token (secret header alone is enough)
- [x] Second dispatch right after the first -> `200 {"dispatched": 0}` (idempotent)
- [x] Notification/push failure -> reminder still claimed/sent, other due reminders still processed, only id + error type logged (no reminder name)
- [x] Existing `/v1/reminders` routes keep their paths after the blueprint prefix change (R1 tests still pass)

## Steps / TODO

Each step ends with: checks (`pytest` inside `backend/`), tick here, commit, push.

- [x] 1. Create `feature/reminders/r2-dispatch` (stacked on `feature/reminders/r1-crud`), confirm `.env` is ignored and `backend/.venv` exists, write this task doc.
- [x] 2. Write failing tests first in `backend/tests/features/reminders/test_reminders_dispatch.py` and confirm they fail for the right reason.
- [x] 3. Implement `services/notifications.py` (lazy FCM wrappers), `services/dispatch.py`, the blueprint path change, and the thin internal route; add the `REMINDERS_DISPATCH_SECRET` line to `backend/.env.example`.
- [x] 4. Run `pytest` in `backend/` (with a local Postgres `TEST_DATABASE_URL` for the `db` tests; otherwise note skipped), tick items, commit, push.
- [x] Final: definition of done (`AGENTS.md` section 11).

## Definition of done

- [x] All changes are inside the reminders lane (plus the allowed `.env.example` line and this task file).
- [x] Tests written first; dispatch secret, due selection, payload, mark-sent, idempotency and failure paths covered.
- [x] Backend: reminders `pytest` passes (`81 passed` with a temporary local Postgres test database; `13 passed, 68 skipped` for the new file locally without `TEST_DATABASE_URL`). Full `backend/` suite: `5 failed, 102 passed, 114 skipped` — only the 5 pre-existing `chat` failures, noted below.
- [x] EN/AR strings and UI checks: not applicable (backend-only task); push copy has EN and AR.
- [x] TODO checklist fully ticked; all steps committed and pushed to `feature/reminders/r2-dispatch`.
- [x] Shared-code proposals: none (the secret is read from `REMINDERS_DISPATCH_SECRET` in the reminders service, matching `chat/gemini_service.py`'s `GEMINI_API_KEY` precedent instead of editing protected `app/core/config.py`).
- [x] No PR opened (the dev did not ask); never merged.

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR description.

_None yet._

## Observed issues (not fixed)

Problems noticed outside the task scope. Reported, not touched.

- `feature/reminders/r1-crud` is not merged into `develop`; R2 is stacked on it (see branch base note). Rebase onto `develop` after R1 merges if GitHub does not auto-adjust the PR base.
- R1's task doc records 5 pre-existing failures in `backend/tests/features/chat/test_job_runner.py` (`app.features.chat.services` has no `GeminiService`), outside the reminders lane and not touched by this task. Confirmed again on this branch: `5 failed, 102 passed, 114 skipped`.
- `TEST_DATABASE_URL` is not set in the shell, so the `db`-fixture tests skip locally (`13 passed, 68 skipped` in `tests/features/reminders/`). The `81 passed` run used a temporary local Postgres database (`aqdy_reminders_tmp_r2`), dropped afterwards.
- `backend/.env.example` gained the `REMINDERS_DISPATCH_SECRET` placeholder (allowed own-feature line); the real `backend/.env` was not read or modified, so the scheduler secret must be set there/Render before R4.
- Push copy is not specified verbatim in the docs; chosen EN/AR strings live in `reminders/services/dispatch.py` (`_PUSH_TEXT`) and may need design sign-off before launch.

## Progress log

- 2026-12-19: Step 1 in progress — created `feature/reminders/r2-dispatch` from `origin/feature/reminders/r1-crud` (`86524f9`), confirmed `backend/.env` is ignored and `backend/.venv` works, wrote this task plan.
- 2026-12-19: Step 2 completed — wrote `backend/tests/features/reminders/test_reminders_dispatch.py` (17 tests). Ran `pytest tests/features/reminders/test_reminders_dispatch.py -q`: `2 passed, 12 skipped, 3 errors` (the FCM fixture errors because `reminders.services.dispatch` does not exist yet; the 2 passing checks are the existing-route sanity checks).
- 2026-12-19: Step 3 completed — added `services/notifications.py`, `services/dispatch.py`, removed the blueprint `url_prefix` in `reminders/__init__.py`/`routes.py` (full paths in decorators) and added `POST /internal/reminders/dispatch`; added the `REMINDERS_DISPATCH_SECRET` placeholder to `backend/.env.example`. Ran `pytest tests/features/reminders/ -q` locally (no `TEST_DATABASE_URL`): `13 passed, 68 skipped`.
- 2026-12-19: Step 4 completed — ran `pytest tests/features/reminders/ -q` against temporary local Postgres `aqdy_reminders_tmp_r2` (dropped afterwards): `81 passed` (R1's 64 + R2's 17). Full `backend/` suite (without `TEST_DATABASE_URL`): `5 failed, 102 passed, 114 skipped`, all 5 failures pre-existing in `tests/features/chat/test_job_runner.py`. Ticked checklist and DoD, ready to commit/push.
