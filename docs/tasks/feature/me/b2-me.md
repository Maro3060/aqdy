# Task: B2 `/v1/me`, plan limits, `check_and_count`

- **Branch:** `feature/me/b2-me`
- **Feature:** `me` (backend)
- **Dev:** MazenGomaa
- **Goal:** `GET/PUT/DELETE /v1/me` and `PUT /v1/me/plan` exactly as in `docs/api-contract.md`, plan limits as
  settings, and `app.features.me.services.limits.check_and_count(user_id, kind)` as in `docs/architecture.md`.

## Scope declaration

Files I expect to create/edit (all in the MazenGomaa lane, `docs/team-plan.md`):

- `backend/app/features/me/__init__.py`, `routes.py`, `services/__init__.py`, `services/profile.py`,
  `services/limits.py`
- `backend/app/core/config.py` (plan limit settings)
- `backend/tests/conftest.py` (real test-database fixtures), `backend/tests/core/test_config.py`,
  `backend/tests/features/me/**`
- `backend/.env.example`, `backend/README.md`

Out of scope: any migration (B1's `users`/`usage` fit), the token check (done in B1), real billing, other
features' code, docs contracts.

## Decisions

- B2 tests run against a **real Postgres** from `TEST_DATABASE_URL` (never `DATABASE_URL`); each test is rolled
  back; without `TEST_DATABASE_URL` they are skipped.
- `check_and_count` counts **inside the caller's transaction** and does not commit: the use is final when the
  caller commits, so a request that fails before its commit costs nothing.
- Limits: `PLAN_STANDARD_SCANS=10`, `PLAN_STANDARD_EXPORTS=5`, `PLAN_PRO_SCANS=`, `PLAN_PRO_EXPORTS=` (empty =
  unlimited, shown as `null`). Period = UTC month `YYYY-MM`.

## Tests to write first

- [x] Settings: defaults, empty = unlimited, bad value fails at startup
- [x] `check_and_count`: counts to the limit then `403 plan_limit_reached`; Pro unlimited; new month starts at
      0; limit 0; caller rollback undoes the count; creates a missing user; two concurrent calls with one use
      left -> exactly one passes
- [x] Endpoints: contract shapes, first-call creation, 401 without token, `PUT` validation (nothing saved on
      400), `DELETE` cascades and 204 with no row, `PUT /plan`

## Steps / TODO

Each step ends with: `pytest` in `backend/`, tick here, commit, push.

- [x] 1. Task file
- [x] 2. Plan limit settings in `config.py` (+ tests)
- [x] 3. Real test-database fixtures in `conftest.py`
- [x] 4. `services/limits.py`: period, limits, usage, `check_and_count` (+ tests)
- [x] 5. `services/profile.py` and `routes.py`: the four endpoints (+ tests)
- [x] 6. `.env.example` and `README.md`
- [ ] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

Docs changes for one `docs/` PR agreed with hh11909 (not edited here):

### Proposal: allow B2's real test database (`AGENTS.md`, section 6, Backend)
- Why: the plan-limit counter is one atomic Postgres statement; a mock cannot prove it is valid or race-safe.
```diff
-- Tests with `pytest` in `backend/tests/`, mirroring `backend/app/`. Never call the real Gemini API or a real database from tests: mock them.
+- Tests with `pytest` in `backend/tests/`, mirroring `backend/app/`. Never call the real Gemini API from tests: mock it.
+  Never use the app's database (`DATABASE_URL`). Tests that need Postgres use the `db` fixture: a separate
+  `TEST_DATABASE_URL`, rolled back per test, skipped when it is not set.
```

### Proposal: state the transaction rule of `check_and_count` (`docs/architecture.md`, shared functions)
```diff
 - `app.features.me.services.limits.check_and_count(user_id: str, kind: Literal["scan", "export"]) -> None`:
   raises the `403 plan_limit_reached` error when the user's monthly limit for `kind` is used up, otherwise
-  counts one use. Called by `chat` (scan) and `pdf` (export).
+  counts one use. Called by `chat` (scan) and `pdf` (export). It counts inside the caller's database
+  transaction and does not commit: the use is final when the caller commits its own work.
```

### Proposal: `docs/team-plan.md`, MazenGomaa task 2
- Why: the Firebase token check was done in B1.
```diff
-2. B2 Firebase token check, `GET/PUT/DELETE /v1/me`, `PUT /v1/me/plan`, `usage` and
+2. B2 `GET/PUT/DELETE /v1/me`, `PUT /v1/me/plan`, `usage` and
```

## Observed issues (not fixed)

- `backend/tests/` has no `__init__.py` files, so two test files with the same name in different folders
  (e.g. two `test_routes.py`) break collection. B2 names its files `test_me_*.py`; the README now says to
  prefix names.

## Progress log

- 2026-12-18: branch fast-forwarded to develop 189468f (no own commits yet); task file (8eaf28e).
- 2026-12-18: plan limit settings (a3425d5); real test-database fixtures (6adf102); limits and
  `check_and_count` (dfd9107); the four endpoints (b51cfdf); README and `.env.example` (103ff1d). 119 tests
  pass with local Postgres as `TEST_DATABASE_URL`; without it the DB tests are skipped and the rest pass.
