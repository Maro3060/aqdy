# Backend conventions

Part of [`AGENTS.md`](../../AGENTS.md) (section 6 for the backend). Read it before you write or change code
in `backend/`.

## 6. Code conventions (Backend: `backend/`, Python 3.12+, Flask)

- Follow the feature-sliced layout in [`docs/architecture.md`](../architecture.md), "Flask backend": `app/core/` plus one folder per feature in `app/features/`, each exposing a `bp` Blueprint that `create_app()` registers by itself. Routes stay thin; Gemini, PDF, FCM and file handling live in the feature's `services/`.
- A backend feature may import another feature's models and public service functions, never edit its files. Shared functions (`check_and_count`, the FCM functions) are mocked from their signatures in `architecture.md` until their owner's code merges.
- Migrations: one Alembic chain. A migration touches only your feature's tables; before merging, its `down_revision` points at the latest migration on `develop` (fix it in a new commit).
- Database changes only through Alembic migrations (SQLAlchemy models). Never edit an applied migration; add a new one.
- Every endpoint matches `docs/api-contract.md` exactly (paths, fields, error codes); every analysis is validated against `docs/analysis-schema.md`.
- Settings only from environment variables (`backend/.env` locally). Add each new one to `backend/.env.example` with a placeholder.
- System prompts live in `backend/prompts/*.md`. Changing a prompt's meaning bumps its `version:` line.
- Tests with `pytest` in `backend/tests/`, mirroring `backend/app/`. Never call the real Gemini API from tests: mock it.
  Never use the app's database (`DATABASE_URL`). Tests that need Postgres use the `db` fixture: a separate
  `TEST_DATABASE_URL`, rolled back per test, skipped when it is not set.
- Add only your own feature's Python packages, pinned, as new lines in `requirements.txt` (new settings: new lines in `.env.example`), and say so in the PR.
