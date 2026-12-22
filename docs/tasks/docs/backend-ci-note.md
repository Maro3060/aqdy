# Task: Docs say CI has no Python job

- **Branch:** `docs/backend-ci-note`
- **Feature:** docs
- **Dev:** MazenGomaa
- **Goal:** Finish #132 item 3: the docs still say CI has no Python job, but `backend-ci.yml` runs
  `pytest` (without a database, so the DB tests are skipped).

## Scope declaration

- `docs/architecture.md` ("Tooling and CI")
- `docs/agents/workflow.md` (section 9.1)
- `docs/tasks/docs/backend-ci-note.md`: this file

Out of scope: CI itself (adding Postgres to `backend-ci.yml` is #131 item 3, hh11909).

## UI reference

None.

## Tests to write first

None (docs only).

## Steps / TODO

- [x] 1. Replace the "no Python job yet" lines with what `backend-ci.yml` does.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

- `backend-ci.yml` runs on pushes to `develop` and `feature/*` only, so pushes to `fix/*` and `backend/*`
  branches run it only through a PR that touches `backend/`.

## Progress log

- 2026-12-22: Updated both lines.
