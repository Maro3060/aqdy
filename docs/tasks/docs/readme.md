# Task: Expand the project README

- **Branch:** `docs/readme`
- **Feature:** `docs`
- **Dev:** docs lane (open to anyone)
- **Goal:** Turn the short root `README.md` into a complete project overview: features, screenshots,
  stack, architecture, project layout, setup, testing, team, docs and license, without changing any
  product behavior or contracts.

## Scope declaration

Files I expect to create/edit (docs lane for a `docs/<task>` branch):

- `README.md`
- `docs/tasks/docs/readme.md`

Out of scope (explicitly not touching): app code, backend code, tests, `pubspec.*`, ARB files,
`docs/api-contract.md`, `docs/analysis-schema.md`, `aqdy-spec.md`, `AGENTS.md`.

## UI reference

None.

## Tests to write first

Docs-only task: no code tests. Verify that every relative link and image path in `README.md` exists,
and that commands match `docs/onboarding.md`, `backend/README.md` and the CI workflows.

- [x] All relative links and images resolve to files in the repo
- [x] Setup and test commands match the existing docs/workflows

## Steps / TODO

Each step ends with: checks, tick here, commit. Push only after dev approval.

- [x] 1. Rewrite `README.md` with overview, features, screenshots, stack, architecture, structure,
  setup, configuration, testing, team, docs and license
- [x] 2. Verify links/images and review diff
- [x] 3. Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

None.

## Observed issues (not fixed)

None.

## Progress log

- 2026-12-23: Created `docs/readme` from `develop` (`cb3add8`) and task file.
- 2026-12-23: Rewrote `README.md`; verified all local links and images exist. Committed as
  `docs(readme): expand project README` (local only, not pushed).
