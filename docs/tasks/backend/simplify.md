# Task: simplify backend groundwork (review follow-up)

- **Branch:** `backend/simplify`
- **Feature:** backend core
- **Dev:** MazenGomaa
- **Goal:** Same behavior with less code in `backend/app/core/` and `backend/app/features/__init__.py`, plus a
  README note on the unmerged local setup/run scripts. No endpoint or response changes.

## Scope declaration

- `backend/app/core/errors.py`: HTTP code table maps status -> code; file name via `Path(...).name`.
- `backend/app/core/config.py`: plan limit defaults written once (the dataclass fields).
- `backend/app/core/db.py`, `backend/app/features/__init__.py`: one shared helper walks the feature packages.
- `backend/README.md`: note on branch `backend/d1-local-scripts` and how to use its scripts.
- This file.

Out of scope: chat, any endpoint, migrations.

## UI reference

None.

## Tests to write first

Refactor only: the existing `tests/core` and `tests/features/me` (109 tests) must pass before and after.
Run with `GEMINI_API_KEY=dummy` until #31 is fixed (chat raises at import without it).

## Steps / TODO

- [x] 1. errors.py: status -> code table, `Path(f.filename).name`
- [x] 2. config.py: limit defaults from the dataclass fields
- [x] 3. One feature-package walker for `register_features` and `load_all_models`
- [x] 4. README: note on `backend/d1-local-scripts`
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- `pytest` in `backend/` fails at collection without `GEMINI_API_KEY`: `chat/gemini_service.py` raises at import
  (reported in #31).

## Progress log

- 2026-12-18: plan; steps 1-4 (9af8a9b, caaa4d3, a8adc7b, 736b324). 109 core and me tests pass; `alembic check` finds no drift.
