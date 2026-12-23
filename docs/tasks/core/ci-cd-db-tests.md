# Task: Run backend DB tests in GitHub Actions with a Postgres service container

- **Branch:** `core/ci-cd-db-tests` (PR into `core/ci-cd`)
- **Feature:** `core` (CI)
- **Dev:** hh11909
- **Goal:** Start an ephemeral Postgres service container in `backend-ci.yml` and set `TEST_DATABASE_URL` so the `db` fixture tests run in CI instead of skipping.

## Scope declaration

Files I expect to edit:

- `.github/workflows/backend-ci.yml`
- `docs/tasks/core/ci-cd-db-tests.md`

Out of scope: application code, migrations, local database setup, shared database credentials.

## UI reference

None.

## Tests to write first

- [x] Workflow YAML parses and defines a Postgres service container with a health check.
- [x] Test step receives `TEST_DATABASE_URL` and fails fast if it is missing.

## Steps / TODO

Each step ends with checks, tick here, commit, push.

- [x] 1. Add Postgres service container, `TEST_DATABASE_URL`, and CI guard.
- [x] 2. Trigger backend CI for `core/ci-cd` PRs and workflow changes.
- [x] Final: verify the workflow in GitHub Actions after opening the PR.

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- `docs/agents/workflow.md` and `docs/architecture.md` on `core/ci-cd` still say CI has no Python job. This branch only changes the workflow; docs can be updated separately on `develop`.

## Progress log

- 2026-12-22: Started branch from `origin/core/ci-cd` (c9933f5). Added Postgres 16 service container, `TEST_DATABASE_URL`, and CI guard. PR #149 opened; Backend CI passed (122 passed, DB tests ran against Postgres).
