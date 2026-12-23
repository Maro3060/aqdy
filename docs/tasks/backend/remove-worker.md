# Task: remove the unused backend worker

- **Branch:** `backend/remove-worker`
- **Feature:** backend groundwork
- **Dev:** MazenGomaa
- **Goal:** Delete `backend/worker.py` (#158). Nothing runs it: Render only starts gunicorn, and jobs run in a
  thread of the web process (`JobRunner.start`). Its non-contract error code `worker_error` goes with it.

## Scope declaration

- `backend/worker.py`: deleted.
- `backend/tests/features/chat/test_job_runner.py`: drop the test that only imports `worker`; use the contract
  code `internal` instead of `worker_error` in one other test.
- `backend/app/features/chat/services/__init__.py`: one comment no longer names `worker.py`.
- This file.

`worker.py` has no owner in the team plan, and the two chat files are in amr0khaled's lane. hh11909 approved the
change for either dev in #158, without a separate proposal.

Out of scope: older task files that mention `worker.py` (they record history).

## UI reference

None.

## Tests to write first

None: this removes code nobody runs. The existing backend tests must still pass.

## Steps / TODO

- [x] 1. Delete the worker, its import test and the leftover references; run `pytest`
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._

## Progress log

- 2026-12-23: Worker removed. `pytest`: 456 passed (457 before, minus the import test).
