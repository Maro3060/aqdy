# Task: D1 shared test backend on Render

- **Branch:** `backend/d1-render`
- **Feature:** backend groundwork
- **Dev:** MazenGomaa
- **Goal:** The shared test backend runs on Render from `develop`, and the repo says how: gunicorn is in
  `backend/requirements.txt` and `backend/README.md` has the Render setup.

## Scope declaration

- `backend/requirements.txt` (one line: gunicorn)
- `backend/README.md` (new "Deploy (Render)" section)
- this file

Out of scope: `docs/onboarding.md`, `docs/architecture.md` (docs lane; they already say Render),
the Render dashboard itself (owner).

## UI reference

None.

## Tests to write first

No code changes, so no new tests. Checked by: `pytest` still passes; the live service answers
`/health` 200 and `/v1/me` 401 without a token; a phone sign-up against it creates a `users` row
(done 2026-12-18 before this branch).

## Steps / TODO

- [x] 1. gunicorn in `requirements.txt`; Render setup in `backend/README.md`
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- `pytest` stops at collection when `GEMINI_API_KEY` is empty or unset (`tests/features/chat/files/test_files.py`:
  ValueError at import). With any dummy value all 123 tests pass. Chat owner: tests should not need a real
  key; `.env.example` should list it.

## Progress log

- 2026-12-18: task file; gunicorn + README Render section. pytest 123 passed (dummy GEMINI_API_KEY);
  live /health 200.
