# Task: start the reminder dispatch loop in `create_app()` (#105)

- **Branch:** `backend/start-dispatch-loop`
- **Feature:** backend groundwork (`backend/app/__init__.py`), for `reminders`
- **Dev:** MazenGomaa
- **Goal:** The web service starts R4's in-process dispatch loop, so due reminders are pushed and marked
  sent without anyone calling the endpoint. Tests prove the loop starts outside tests and never in tests.

## Scope declaration

- `backend/app/__init__.py` (apply R4's proposal from `docs/tasks/feature/reminders/r4-scheduler.md`)
- `backend/tests/core/test_app.py` (two tests)
- `backend/README.md` (Render settings table: `FIREBASE_CREDENTIALS`, `REMINDERS_DISPATCH_SECRET`)
- this file

Out of scope: `backend/app/features/reminders/**` (8asmalaHesham's; `start_dispatch_loop` is used as is),
an outside scheduler (GitHub Action), Render dashboard settings.

## UI reference

None.

## Tests to write first

- [x] `create_app` with `testing=False` calls `start_dispatch_loop(app)` once
- [x] `create_app` with `testing=True` does not call it

## Steps / TODO

- [x] 1. Tests (fail first), then the `create_app()` hook
- [x] 2. README: Render environment settings
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None: `backend/app/__init__.py` and `backend/README.md` are in MazenGomaa's lane.

## Observed issues (not fixed)

- `backend/worker.py` also calls `create_app()`, so if it is ever run it starts its own loop. Harmless: each
  reminder is claimed atomically, so two loops cannot double-send. Render does not run it today (jobs run in
  a thread of the web process).
- The free Render web service sleeps after 15 minutes idle and the loop sleeps with it; due reminders go
  out on the first run after it wakes.
