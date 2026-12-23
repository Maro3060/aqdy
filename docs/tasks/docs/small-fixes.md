# Task: Small docs and config fixes

- **Branch:** `docs/small-fixes`
- **Feature:** docs
- **Dev:** MazenGomaa
- **Goal:** Fix three small things found while reading the repo.

## Scope declaration

- `backend/.env.example`: add the missing `GEMINI_API_KEY` placeholder (`gemini_service.py` needs it).
- `docs/agents/workflow.md` (9.1) and `docs/architecture.md` ("Tooling and CI"): backend CI runs a
  Postgres 16 service since #149, so the DB tests run there (the docs still said they are skipped).
- `pr_body.txt` (repo root): delete; a leftover PR body from the Gemini service PR (ac87474).
- `docs/tasks/docs/small-fixes.md`: this file

`backend/.env.example` and the root file are outside the docs lane: this PR gets the `shared-change` label.

Out of scope: any code or CI change.

## UI reference

None.

## Tests to write first

None (docs and config placeholder only).

## Steps / TODO

- [x] 1. Add `GEMINI_API_KEY` to `backend/.env.example`.
- [x] 2. Update the backend CI lines in `workflow.md` and `architecture.md`.
- [x] 3. Delete `pr_body.txt`.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

- `backend/.env.example`: one placeholder line, no real key.
- `pr_body.txt`: deleted (not used by any tool or doc).

## Observed issues (not fixed)

_None._

## Progress log

- 2026-12-22: All three fixes.
