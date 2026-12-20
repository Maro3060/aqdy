# Aqdy backend (Flask)

The app talks only to this server. It checks Firebase ID tokens, stores data in Postgres (Supabase) and
calls Gemini. See `docs/architecture.md` and `docs/api-contract.md` at the repo root.

## Setup

Needs Python 3.12 or newer. From `backend/`:

```sh
python -m venv .venv
.venv/Scripts/activate        # Windows (Git Bash: source .venv/Scripts/activate)
# source .venv/bin/activate   # macOS / Linux
pip install -r requirements.txt
cp .env.example .env          # then fill in .env; never commit it
```

`DATABASE_URL` is your Supabase **transaction pooler** URL (port 6543) with the psycopg 3 driver:
`postgresql+psycopg://USER:PASSWORD@HOST:6543/postgres`.

Plan limits per month (`PLAN_STANDARD_SCANS`, `PLAN_STANDARD_EXPORTS`, `PLAN_PRO_SCANS`, `PLAN_PRO_EXPORTS`)
are optional: by default Standard has 10 scans and 5 exports, Pro is unlimited. Empty means unlimited.

## Database

```sh
alembic upgrade head          # create or update the tables
```

## Run

```sh
flask --app app:create_app run                  # http://localhost:5000/health
flask --app app:create_app run --host 0.0.0.0   # reachable from a phone on the same network
```

### Optional: setup and run scripts

Branch `backend/d1-local-scripts` (not merged; written before the Render backend) has one-click scripts for
the steps above: `setup.sh` / `setup.bat` (makes `.venv`, installs the packages, copies `.env.example` to
`.env` if there is none) and `run.sh` / `run.bat` (starts Flask on port 5000; extra arguments go to
`flask run`). Most devs do not need them: the app can use https://aqdy.onrender.com. To use them, from the
repo root, copy them into your working tree (they stay untracked: do not commit them):

```sh
git fetch origin
git restore --source origin/backend/d1-local-scripts -- backend/setup.sh backend/setup.bat backend/run.sh backend/run.bat
sh backend/setup.sh            # Windows: backend\setup.bat
sh backend/run.sh              # Windows: backend\run.bat
```

## Deploy (Render)

The shared test backend is a Render web service (free plan) built from `develop`:
https://aqdy.onrender.com. It sleeps after 15 minutes idle; the first request then takes 30-60 s.

| Setting | Value |
|---|---|
| Root directory | `backend` |
| Build command | `pip install -r requirements.txt` |
| Start command | `alembic upgrade head && gunicorn --bind 0.0.0.0:$PORT --timeout 120 --threads 8 "app:create_app()"` |
| Environment | `PYTHON_VERSION`, `DATABASE_URL` (shared Supabase pooler), `FIREBASE_PROJECT_ID`, `GEMINI_API_KEY`, `FIREBASE_CREDENTIALS` (path of the service-account JSON, added as a Render secret file: `/etc/secrets/<file>`; without it no push is sent), `REMINDERS_DISPATCH_SECRET` (optional: only for calling `POST /internal/reminders/dispatch` by hand or from an outside scheduler) |

The start command applies new migrations on every deploy. `--threads 8` matters: each open job stream
(`GET /v1/jobs/{id}/events`) holds a thread until the job ends, so a single-threaded worker would block
every other request meanwhile. Jobs themselves run in a background thread of the web process
(`JobRunner.start`). Due reminders are sent by a loop in another background thread, every 5 minutes
(`start_dispatch_loop`); it sleeps with the service, so a reminder can go out late. A restart or sleep kills running jobs and their temp files: the job stream reports
such a job (no change for 10 minutes) as `error` `internal`, and the user uploads again. gunicorn does not run on Windows; use
`flask run` locally. Only the backend lead changes the service settings; ask them for the values.

## Test

```sh
python -m pytest
```

Tests never touch Firebase, Gemini or the app's database (`DATABASE_URL`). Tests that use the `db` fixture
(the `me` tests) run on a separate local Postgres from `TEST_DATABASE_URL`: the fixture migrates it and rolls
back each test. Without `TEST_DATABASE_URL` those tests are skipped. To run them, create an empty database
(e.g. `createdb aqdy_test`) and set `TEST_DATABASE_URL=postgresql+psycopg://postgres@localhost:5432/aqdy_test`
in `.env`. Never point it at a database whose data you need.

## Adding a feature

1. Your package is `app/features/<feature>/`. Expose a Blueprint named `bp` in its `__init__.py`:
   `create_app()` registers it by itself. Never edit `app/__init__.py` or `app/core/`.
2. Tables go in your own `app/features/<feature>/models.py` (subclass `app.core.db.Base`).
3. New or changed tables: a new migration (`alembic revision --autogenerate -m "..."`, then review it).
   Before merging, its `down_revision` is the latest migration on `develop`.
4. Tests in `tests/features/<feature>/`; the `client`, `fake_firebase`, `auth_header` and `db` fixtures
   come from `tests/conftest.py`. Test file names must be unique across `tests/` (there are no
   `__init__.py` files), so prefix them, e.g. `test_reminders_routes.py`.
5. Plan limits: call `app.features.me.services.limits.check_and_count(user_id, "scan" | "export")` before the
   work. It raises `403 plan_limit_reached`, or counts one use inside your transaction: the use is final
   when you commit, so a request that fails before its commit costs the user nothing.

A protected route and an error, in short:

```python
from flask import Blueprint, g
from app.core.auth import require_auth
from app.core.errors import ApiError

bp = Blueprint("reminders", __name__, url_prefix="/v1/reminders")

@bp.get("/<rid>")
@require_auth                       # 401 unauthorized without a valid token; sets g.user_id
def get_reminder(rid):
    raise ApiError(404, "not_found", "Reminder not found")  # body: {"error": {"code", "message"}}
```

Use `app.core.db.session` for queries. In a background thread, call `session.remove()` when the job ends.
