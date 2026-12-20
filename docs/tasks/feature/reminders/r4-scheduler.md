# Task: R4 — scheduler for reminder dispatch on the shared test backend

- **Branch:** `feature/reminders/r4-scheduler`
- **Feature:** `reminders`
- **Dev:** `8asmalaHesham`
- **Goal:** Something calls reminder dispatch on the shared Render test backend every few minutes,
  so due reminders are pushed and marked sent. Team lead chose **Option B** (2026-12-20): a free
  in-process 5-minute dispatch loop in the web service. The loop helper and tests are implemented in
  the reminders lane; starting it from protected `create_app()` is proposed below and awaits approval.

> **Status (2026-12-20):** R1/R2 are merged into `origin/develop` and the live test backend serves
> dispatch (`GET /health` `200`, unsigned `POST /internal/reminders/dispatch` `401`); the dev
> confirmed a signed `200` locally. Option B is chosen and `start_dispatch_loop` + tests are in the
> working tree (uncommitted; commit/push withheld by dev instruction). Still open: approval for the
> protected `backend/app/__init__.py` change that starts the loop in `create_app()`, Render deploy
> with `REMINDERS_DISPATCH_SECRET` set (Render settings belong to the backend lead; the secret is
> shared privately and never committed or written in this task file), and end-to-end scheduled-run
> verification. Server URL choice (`aqdy` vs `aqdy-reminders-test`) is left untouched.

## Scope declaration

Files expected to create/edit (inside `backend/app/features/reminders/**`,
`backend/tests/features/reminders/**`, this task file, and allowed own-feature lines in
`backend/.env.example` / `backend/requirements.txt`):

- `backend/app/features/reminders/services/dispatch.py` (add Option B `start_dispatch_loop` /
  `_dispatch_loop`, reusing existing `dispatch_due_reminders()`)
- `backend/tests/features/reminders/test_reminders_scheduler.py` (unit tests for the loop)
- `docs/tasks/feature/reminders/r4-scheduler.md` (plan, Option B record, proposals, verification log)

No new packages, requirements lines, `.env.example` lines, migrations or endpoints. R1/R2's
`POST /internal/reminders/dispatch` endpoint and its dispatch logic are unchanged.

Out of scope (explicitly not touching):

- `backend/app/__init__.py` (protected; exact proposal below, **not applied** pending approval)
- `backend/README.md` (protected, D1 scope; proposal below, not applied)
- Render dashboard / service and environment settings (backend lead; secret shared privately)
- third-party cron services (dropped: team lead wants Render only)
- `backend/.env` (never read or edited), `docs/api-contract.md`, `docs/architecture.md` (protected;
  already define the scheduler behavior), R3 Flutter screen/push tap handling
- server URL choice (`aqdy` vs `aqdy-reminders-test`), left untouched

## UI reference

None (backend ops/scheduler task).

## Contract and design notes

From `docs/api-contract.md` ("Reminders -> Sending"), `docs/architecture.md` ("Reminders", "Environments")
and R2:

- `POST /internal/reminders/dispatch` is not an app endpoint and requires no Firebase bearer token.
- Header `X-Dispatch-Secret` must equal the `REMINDERS_DISPATCH_SECRET` environment setting (constant-time
  compare, fail closed). Missing, wrong or unconfigured secret returns `401 unauthorized`.
- Success returns `200 {"dispatched": <number of reminders claimed>}`; no due reminders -> `dispatched: 0`.
- Each due reminder (`sent=false`, `remind_at <= now` in UTC) is claimed atomically, then gets one
  `reminder_due` notification and FCM push per device with data
  `{"type": "reminder_due", "chat_id": ..., "reminder_id": ..., "notification_id": ...}`, push copy in the
  user's stored locale, then stays `sent: true`. Overlapping calls cannot double-send.
- The HTTP dispatch call also wakes the sleeping Render free instance (first request after 15 min idle
  takes 30-60 s). Option B calls the same `dispatch_due_reminders()` directly inside the web process.
- Logs contain only ids/counts and error types, never reminder names, contract text or secrets.

## Scheduler decision: Option B — in-process 5-min dispatch loop (team lead, 2026-12-20)

Chosen Render-only scheduler: a background loop inside the existing web service (the paid Render
Cron Job option was dropped). Implementation:

- `DEFAULT_DISPATCH_INTERVAL_SECONDS = 300` (5 minutes) in
  `backend/app/features/reminders/services/dispatch.py`; tunable through the helper's
  `interval_seconds` argument (no new env setting).
- `start_dispatch_loop(app, interval_seconds=300, *, stop_event=None)` starts one daemon thread named
  `reminders-dispatch` and records it in `app.extensions["reminders_dispatch_loop"]` under a module
  lock. A second call while that thread is alive returns `None` and spawns no duplicate loop.
- Each run opens `app.app_context()`, calls the existing `dispatch_due_reminders()` once (no
  duplicated dispatch logic), logs only the dispatched count, and calls `session.remove()` in
  `finally` to clean the thread's scoped DB session.
- The loop runs once immediately at start, then waits `interval_seconds` between runs. On a free
  Render web service, the first inbound request after a sleep wakes/restarts the process, starts the
  loop and dispatches due reminders promptly.
- Failures are caught per run, logged by exception type only (never reminder names, contract text or
  secrets), and the loop continues at the next interval.
- Wiring: protected `create_app()` must call `start_dispatch_loop(app)` after
  `register_features(app)` when not `TESTING` (proposal below; not applied yet).

Trade-offs:

- **Pauses whenever the free web service sleeps.** Free Render web services spin down after 15
  minutes without inbound traffic and the thread dies with the process. Due reminders stay
  `sent=false` and are claimed on the next run after wake; they are not lost.
- Deploys and restarts kill/restart the loop; there is no external run history (app logs only:
  `reminders dispatch: dispatched N` and failure type).
- One loop per gunicorn worker process (today one worker, `--threads 8`). A future `--workers > 1`
  would give one loop per worker; R2's atomic claim prevents double sends, at the cost of extra
  queries.
- No extra Render service or cost, and no secret header is needed inside the process because the
  loop uses `dispatch_due_reminders()` directly. It differs from the protected docs' "outside
  scheduler" wording, which would need agreement if Option B lands permanently.

## Tests to write first

Automated unit tests (`backend/tests/features/reminders/test_reminders_scheduler.py`), written before
the implementation and passing on 2026-12-20:

- [x] Default interval is 300 seconds (5 minutes)
- [x] Loop runs `dispatch_due_reminders()` inside a Flask app context on the daemon thread and stops
  on `stop_event`
- [x] Loop repeats at the configured interval
- [x] A second `start_dispatch_loop()` for the same app returns `None` and spawns no duplicate loop
- [x] A run failure is logged by exception type only (no reminder details) and the loop keeps running

Operational verification checks, run on the shared test backend:

- [x] Render deploy from `develop` includes R2: `GET /health` -> `200`, unsigned
  `POST /internal/reminders/dispatch` -> `401 unauthorized` live, and the dev confirmed a signed
  `200` locally; wrong-secret/unconfigured `401` is covered by the R2 tests
- [ ] Scheduler runs: Option B -> the app log shows the loop run, and a due reminder is dispatched on
  the first request after the service wakes
- [ ] End-to-end with a made-up reminder on a test account: due reminder produces one `reminder_due`
  notification + FCM push, flips to `sent: true` / `past`; the next run returns `dispatched: 0` (no
  duplicate); test rows cleaned up afterwards
- [ ] No secret, reminder name or contract text appears in the repo, task file, URL query or logs
  (unit tests assert loop-error logs contain only the exception type; live log check pending E2E)

## Steps / TODO

Each step normally ends with: checks for what was touched, tick here, commit, push. This update
intentionally leaves commit/push undone per dev instruction.

- [x] 1. Create `feature/reminders/r4-scheduler` from updated `develop`, confirm `.env` is ignored and
  `backend/.venv` exists, write this task plan.
- [x] 2. Confirm the Render deploy of the merged R1/R2 (`develop`) and the secret setting:
  `/health` `200`, unsigned dispatch `401` live; dev confirmed signed `200` locally (2026-12-20).
  Wrong-secret `401` is covered by the R2 tests.
- [x] 3. Team lead chose **Option B** (in-process 5-minute dispatch loop) on 2026-12-20; recorded
  the choice and settings here (never the secret).
- [x] 4. Implement in-lane `start_dispatch_loop` reusing `dispatch_due_reminders()` and unit tests;
  `pytest tests/features/reminders` passes (`18 passed, 70 skipped` without `TEST_DATABASE_URL`) and
  full backend `pytest` passes (`183 passed, 213 skipped`); left uncommitted per dev instruction.
- [ ] 5. Land the protected `create_app()` proposal below (`backend/app/__init__.py`) so the loop
  starts once per non-testing process. **Needs approval** (protected file; not edited).
- [ ] 6. Deploy the wired loop and run the end-to-end verification checklist on the shared test
  backend (due reminder -> one notification + push, `sent: true`, next run `dispatched: 0`, clean up
  test rows), record results below, tick DoD, commit and push this task branch.
- [ ] Final: definition of done (AGENTS.md section 11).

## Definition of done

- [x] All changes are inside the reminders lane (`git diff --stat` / `git status`: only
  `backend/app/features/reminders/services/dispatch.py`,
  `backend/tests/features/reminders/test_reminders_scheduler.py`, and this task file; uncommitted).
- [x] Tests written first; new backend loop helper is covered by unit tests
  (`test_reminders_scheduler.py`); endpoints unchanged and still match `docs/api-contract.md`.
- [x] Backend: `pytest tests/features/reminders` passes (`18 passed, 70 skipped` without
  `TEST_DATABASE_URL`); full `pytest` in `backend/` passes (`183 passed, 213 skipped`).
- [x] EN/AR strings and UI checks: not applicable (no UI or strings changed).
- [ ] TODO checklist fully ticked; all steps committed and pushed to
  `feature/reminders/r4-scheduler` (blocked on protected `create_app()` approval, deploy/E2E and
  withheld commit/push; commit/push intentionally not done in this update).
- [ ] Shared-code proposals written in this task file and copied to the PR description if a PR is
  opened: documented below, not applied; no PR opened, so PR-description copy is still pending if a
  PR is requested.
- [x] No PR opened unless the dev asks; never merged.

## Shared-code proposals

Changes needed in protected paths. Do **not** apply them; the dev decides. Copy these into the PR
description if a PR is opened.

### Proposal: start the dispatch loop in `create_app()`

- File: `backend/app/__init__.py` (protected; "Never edit `app/__init__.py` or `app/core/`")
- Why: Option B's loop helper is implemented in this lane, but it must be started once per
  non-testing process when the app is created. `start_dispatch_loop(app)` is idempotent per app and
  already guards against duplicate loops; the `TESTING` check keeps pytest apps loop-free.
- Status: **not applied; awaiting backend lead approval** (dev explicitly declined editing
  protected `backend/app/__init__.py` on 2026-12-20).
- Exact proposed `backend/app/__init__.py` after the change (only the import line and the final
  `if` block are new):

```python
"""Aqdy Flask app factory."""

from flask import Flask

from app.core.config import Settings
from app.core.db import init_db
from app.core.errors import register_error_handlers
from app.core.health import health_bp
from app.features import register_features
from app.features.reminders.services.dispatch import start_dispatch_loop


def create_app(settings: Settings | None = None) -> Flask:
    settings = settings or Settings.from_env()
    app = Flask(__name__)
    app.config["SETTINGS"] = settings
    app.config["TESTING"] = settings.testing
    register_error_handlers(app)
    init_db(app)
    app.register_blueprint(health_bp)
    register_features(app)
    if not app.config.get("TESTING"):
        start_dispatch_loop(app)
    return app
```

### Proposal: list `REMINDERS_DISPATCH_SECRET` in the Render settings table

- File: `backend/README.md` ("Deploy (Render)" settings table)
- Why: dispatch requires the secret to be set in Render's environment; README lists the other
  Render environment variables but omits this one. R2 already added the placeholder to
  `backend/.env.example` (own lane).
- Status: **not applied** (protected D1 path).

```diff
-| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY` |
+| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY`, `REMINDERS_DISPATCH_SECRET` (matches the dispatch `X-Dispatch-Secret` header) |
```

## Observed issues (not fixed)

Problems noticed outside the task scope. Reported, not touched.

- `REMINDERS_DISPATCH_SECRET` must be set in Render's environment before the scheduler can work; the
  value is not in the repo (only the placeholder in `backend/.env.example` on R2) and must be shared
  privately with the backend lead.
- Free Render web services spin down after 15 minutes idle, so Option B's in-process loop pauses
  while the service is asleep (due reminders stay due and dispatch on the next run after wake).
  There is no free Render-only option that runs unattended while asleep.
- The local `backend/.venv` was missing three pinned packages (`fpdf2`, `uharfbuzz`, `pypdf`) needed
  by the merged pdf feature when `create_app()` loads; installing `requirements.txt` into `.venv`
  fixed the test run (no repo files changed).

## Progress log

- 2026-12-19: Step 1 completed — read `AGENTS.md`, `docs/agents/lanes.md`, `workflow.md`, `backend.md`,
  `docs/team-plan.md` (`8asmalaHesham` section), `docs/api-contract.md`, `docs/architecture.md`,
  `backend/README.md`, `docs/onboarding.md`, and the R2 task doc; confirmed `develop` = `origin/develop` at
  `ebf2dd8`, working tree clean, `backend/.env` ignored, `backend/.venv` present, no existing R4 branch;
  created `feature/reminders/r4-scheduler` from `develop` and wrote this plan.
- 2026-12-19: Dev chose cron-job.org every 5 minutes for the outside scheduler; recorded its URL, method,
  header, schedule and the 30 s timeout / Render cold-start behavior above. The job itself is still to be
  created after R1/R2 merge, the Render deploy, and `REMINDERS_DISPATCH_SECRET` being set on Render.
- 2026-12-19: Team lead changed the decision: **Render only**, no third-party cron service. Replaced the
  cron-job.org setup with the two Render-only options (paid Render Cron Job vs. free in-process loop) and
  their trade-offs; recommended Option A. Fetched `origin` and confirmed R1 (`c944b3d`) and R2
  (`363ee20`) are merged into `origin/develop`, but the live service still answers `404` for both
  `/v1/reminders` and `/internal/reminders/dispatch` (`/health` `200`), so it has not redeployed the
  merged code yet. Recorded that as the current blocker.
- 2026-12-20: Live check after redeploy: `origin/develop` merged into this branch (0 behind), `/health`
  `200`, unsigned `POST /internal/reminders/dispatch` `401`; signed `200` confirmed by dev locally.
  Stale `404` blocker removed.
- 2026-12-20: Team lead chose **Option B**. Checked `docs/agents/lanes.md` and `workflow.md`:
  `backend/app/__init__.py` is protected, so it was not edited; exact `create_app()` proposal left
  below awaiting approval. Implemented in-lane `DEFAULT_DISPATCH_INTERVAL_SECONDS = 300`,
  `start_dispatch_loop()` and `_dispatch_loop()` in
  `backend/app/features/reminders/services/dispatch.py`, reusing `dispatch_due_reminders()` (no
  duplicated dispatch logic): one daemon loop per app under a lock, app context, count/error-type-only
  logging, `session.remove()` per run, failures do not stop later runs. Added 5 tests in
  `backend/tests/features/reminders/test_reminders_scheduler.py` (written first; failed before
  implementation); `pytest tests/features/reminders -q` -> `18 passed, 70 skipped` (DB tests skipped
  without `TEST_DATABASE_URL`), full backend `pytest -q` -> `183 passed, 213 skipped`. Updated this
  task file; commit/push intentionally withheld per dev instruction.
- 2026-12-20: Dev declined editing protected `backend/app/__init__.py`; recorded the exact
  proposed `create_app()` snippet in the proposal below for backend-lead approval. In-lane work is
  complete in the working tree (uncommitted).
