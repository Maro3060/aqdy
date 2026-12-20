# Task: Refund scan when an analysis job fails (#81)

- **Branch:** `fix/chat/refund-failed-scan`
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Return one monthly scan when an `analysis` job transitions to `failed`, atomically and at most once per job, in the same transaction as the status change.
- **Dependencies:** `app.features.me.services.limits.refund_use` (MazenGomaa, not yet merged — mocked in `notification_service.py` per `docs/team-plan.md`).

## Scope Declaration
- `backend/app/features/chat/services/notification_service.py` — add temporary `refund_use(user_id: str, kind: str, period: str) -> None` mock placeholder until `me` lands it.
- `backend/app/features/chat/services/__init__.py` — guard `JobRunner.update_job_status` with `WHERE status IN ('queued', 'running')`, call `refund_use(job.user_id, "scan", current_period(created_at))` in the same transaction when an `analysis` job becomes `failed`.
- `backend/tests/features/chat/test_job_runner.py` — unit tests covering refund on failure, no refund on completion, no double refund, no refund on follow-up, stale job refund, month-boundary period, same-transaction commit order.
- `docs/tasks/fix-chat-refund-failed-scan.md` — this file.

Out of scope:
- Editing `backend/app/features/me/services/limits.py` (MazenGomaa's lane).
- Wiring real `app.features.notifications.services.fcm` in `notification_service.py` (tracked as a separate follow-up task).
- Adding a `usage_period` column to `jobs` (accepted tiny UTC month-end edge between `check_and_count` and `INSERT INTO jobs`).

## Proposed Shared Function (`app.features.me.services.limits`)

```python
def refund_use(user_id: str, kind: Kind, period: str) -> None:
```
- Runs inside the caller's transaction; does not commit.
- Decrements `usage.scans` (or `exports`) for `(user_id, period)` with floor at 0.
- No-op if the row does not exist.

## Tests to Write First
- [x] `test_failed_analysis_refunds_scan_once` — `ai_failed` calls `refund_use(user_id, "scan", period)` once before commit
- [x] `test_completed_analysis_does_not_refund` — completed analysis does not call `refund_use`
- [x] `test_failing_already_ended_job_does_not_refund_or_notify` — `rowcount == 0` skips refund and notifications
- [x] `test_failed_follow_up_does_not_refund` — failed follow-up does not call `refund_use`
- [x] `test_fail_if_stale_analysis_refunds_once` — stale analysis job transitions via `update_job_status` and refunds once
- [x] `test_failed_analysis_refunds_created_month_not_current` — job created in previous UTC month passes that `YYYY-MM`
- [x] `test_failed_analysis_refund_runs_before_commit_in_same_transaction` — `refund_use` executes in the same transaction before `db.commit()`

## Steps / TODO
- [x] 1. Post plan summary comment on issue #81
- [x] 2. Write tests first in `backend/tests/features/chat/test_job_runner.py`
- [x] 3. Add mock `refund_use` in `notification_service.py` and atomic guard + refund in `JobRunner.update_job_status`
- [x] 4. Run `pytest tests/features/chat tests/core` (137 passed, 5 skipped)
- [x] 5. Commit and push `fix/chat/refund-failed-scan`, open PR targeting `develop`

## Observed issues (not fixed)
- `backend/app/features/chat/services/notification_service.py` still holds mock `send_to_user` / `add_notification` even though N1 (`app.features.notifications.services.fcm`) is now on `develop`. Track as a separate follow-up task.

## Progress log
- 2026-12-20: Branched `fix/chat/refund-failed-scan` from `origin/develop` (`82d94ba`). Posted plan summary on issue #81.
- 2026-12-20: Added TDD tests (7 failed before impl), mock `refund_use` in `notification_service.py`, atomic status guard + refund in `JobRunner.update_job_status`. `pytest tests/features/chat tests/core` → 137 passed, 5 skipped.
