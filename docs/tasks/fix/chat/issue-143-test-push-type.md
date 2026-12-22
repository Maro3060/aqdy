# Task: Fix issue #143 chat backend DB test push payload

- **Branch:** `fix/chat/issue-143-test-push-type`
- **Feature:** `chat` (backend)
- **Dev:** amr0khaled
- **Goal:** Update the stale DB notification test so it expects the production push payload with `"type": "analysis_done"`.

## Scope declaration

Files I expect to edit (all in the amr0khaled lane, `docs/team-plan.md`):

- `backend/tests/features/chat/routes/test_job_flow_db.py`
- `docs/tasks/fix/chat/issue-143-test-push-type.md`

Out of scope: production code, migrations, other features, docs contracts.

## UI reference

None.

## Tests to write first

- [x] `test_completed_analysis_creates_notification_row_in_db` asserts `"type": "analysis_done"` in the `send_to_user` data.

## Steps / TODO

Each step ends with: pytest, tick here, commit, push.

- [x] 1. Update the expected push data in `test_job_flow_db.py`
- [x] 2. Run the DB test and backend test suite
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- Local full `pytest` fails 15 PDF tests because `uharfbuzz` is not installed in this environment. Unrelated to this task.
- DB tests skip locally without `TEST_DATABASE_URL`; the test will run in GitHub Actions.

## Progress log

- 2026-12-22: Started branch from `origin/develop` (9fb332f). Updated the expected push data to include `"type": "analysis_done"`. Chat tests: 120 passed, 5 skipped (DB tests skipped locally). Commit e48ea41.
