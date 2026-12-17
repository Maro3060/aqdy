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

## Database

```sh
alembic upgrade head          # create or update the tables
```

## Run

```sh
flask --app app:create_app run                  # http://localhost:5000/health
flask --app app:create_app run --host 0.0.0.0   # reachable from a phone on the same network
```

## Test

```sh
python -m pytest
```

Tests never touch a real database, Firebase or Gemini.

## Adding a feature

1. Your package is `app/features/<feature>/`. Expose a Blueprint named `bp` in its `__init__.py`:
   `create_app()` registers it by itself. Never edit `app/__init__.py` or `app/core/`.
2. Tables go in your own `app/features/<feature>/models.py` (subclass `app.core.db.Base`).
3. New or changed tables: a new migration (`alembic revision --autogenerate -m "..."`, then review it).
   Before merging, its `down_revision` is the latest migration on `develop`.
4. Tests in `tests/features/<feature>/`; the `client`, `fake_firebase` and `auth_header` fixtures come
   from `tests/conftest.py`.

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
