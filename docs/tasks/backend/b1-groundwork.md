# Task: B1 Flask groundwork

- **Branch:** `backend/b1-groundwork`
- **Feature:** backend groundwork (`backend/app/core`, shared)
- **Dev:** MazenGomaa
- **Goal:** A Flask app factory with config, db session, JSON error format, `/health`, Firebase
  `require_auth`, models for all 9 tables and the first Alembic migration, fully tested without a database
  or network.

## Scope declaration

Files I expect to create/edit:

- `backend/.gitignore`, `backend/requirements.txt`, `backend/.env.example`, `backend/README.md`
- `backend/app/__init__.py`, `backend/app/core/**`, `backend/app/features/__init__.py`
- `backend/app/features/{me,chat,pdf,history,notifications,reminders}/__init__.py` (empty) and
  `models.py` for `me`, `chat`, `notifications`, `reminders`
- `backend/alembic.ini`, `backend/migrations/**` (env.py, script.py.mako, first version)
- `backend/tests/conftest.py`, `backend/tests/core/**`
- this file

Out of scope (explicitly not touching): `/v1/me`, `usage` logic, `check_and_count` (B2); feature routes;
CI Python job (hh11909's file); `docs/team-plan.md`.

## Tests to write first

- [x] App and config: `/health`, `Settings.from_env` (missing/blank vars), clear error without `DATABASE_URL`
- [x] Error format: `ApiError`, 404/405, 400, 413, unhandled 500 hides text
- [x] `require_auth`: missing/malformed header, bad/expired token, good token, non-Firebase failure -> 500
- [x] DB session (no connect, removed on teardown) and feature auto-registration (fake packages)
- [x] Models: 9 tables, FKs to users and chats CASCADE, JSONB, string uid PK
- [x] Migration: offline SQL has every table and the CASCADEs; single head

## Steps / TODO

Each step ends with: tests, tick here, commit, push.

- [x] 1. Scaffold, config, app factory, health
- [x] 2. Error format
- [x] 3. Firebase `require_auth`
- [x] 4. DB session and feature registration
- [x] 5. Models for all 9 tables
- [x] 6. Alembic and the first migration (live check on a local Postgres 18: passed; Supabase pooler: not yet)
- [x] 7. README and definition of done
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

### Proposal: Python job in CI (hh11909)
- File: `.github/workflows/ci.yml`
- Why: CI has no Python job; backend tests run only locally today.
```yaml
  backend:
    runs-on: ubuntu-latest
    defaults:
      run:
        working-directory: backend
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.12"
      - run: pip install -r requirements.txt
      - run: python -m pytest
```

## Observed issues (not fixed)

- `docs/team-plan.md` still lists the token check (`require_auth`) under B2; B1 now ships it. Fix in a
  later docs PR.
- `backend/.gitignore` (`.venv/`, `__pycache__/`, `.pytest_cache/`) is added by B1 (owner's decision).
- The CI lane check warns on backend paths until it reads per-dev Owns lists (hh11909).
- Live migration check passed on a local Postgres 18 (not Supabase): `alembic upgrade head`,
  `alembic check` (no changes), `downgrade base`, `upgrade head`; all 9 tables created. 20 repeated
  queries on one connection run with 0 server-side prepared statements. Still open: the same check
  through the Supabase transaction pooler (port 6543).

## Progress log

- 2026-12-17: Tasks 1-7 done: app factory, config, health, error format, require_auth, db session,
  feature registration, 9 models, first migration, README. 43 tests pass with no DB or network.
- 2026-12-17: Live check on a local Postgres 18: migration up/check/down/up OK, repeated queries OK
  with no prepared statements. 47 tests pass.
