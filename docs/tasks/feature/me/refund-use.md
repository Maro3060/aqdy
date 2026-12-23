# Task: refund_use, give one counted use back (#81)

- **Branch:** `feature/me/refund-use`
- **Feature:** `me`
- **Dev:** MazenGomaa
- **Goal:** A shared `refund_use(user_id, kind, period)` next to `check_and_count`, so chat can give the scan
  back when an analysis job fails. Signature agreed with amr0khaled in #81; the caller is PR #93.

## Scope declaration

- `backend/app/features/me/services/limits.py`
- `backend/tests/features/me/test_me_limits.py`
- `docs/tasks/feature/me/refund-use.md`

Out of scope: the chat code that calls it (amr0khaled, #93).

## UI reference

None.

## Tests to write first

- [x] Gives back one use of the given kind only
- [x] Never goes below 0; no usage row: does nothing
- [x] Changes only the given user and month
- [x] A refund at the limit allows exactly one more use
- [x] Does not commit: a caller rollback undoes it
- [x] Unknown kind raises `ValueError`

## Steps / TODO

- [x] 1. Tests, failing because `refund_use` does not exist
- [x] 2. Implement `refund_use`
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

`docs/architecture.md` lists the shared functions. Add `refund_use` there in a `docs/` PR:

```diff
+- `app.features.me.services.limits.refund_use(user_id: str, kind: Literal["scan", "export"], period: str) -> None`:
+  gives back one use counted in `period` (`YYYY-MM`), never below 0. Runs in the caller's transaction, does not commit.
```

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-20: Tests first (7 failing), then `refund_use`. Full backend `pytest`: 403 passed, with the test database.
