# Task: close the chat task-file checkboxes

- **Branch:** `feature/chat/close-task-files`
- **Feature:** `chat`
- **Dev:** Maro3060
- **Goal:** tick the two remaining Final boxes in the chat task files after PRs #84 and #88 merged
  into `develop`.

## Scope declaration

Docs-only follow-up inside the chat lane:

- `docs/tasks/feature/chat/fake-job-persist.md`
- `docs/tasks/feature/chat-page.md`
- `docs/tasks/feature/chat/close-task-files.md`

Out of scope: any Flutter or backend code, protected shell wiring (issue #85), real config files.

## UI reference

None.

## Tests to write first

None (docs-only).

## Steps / TODO

- [x] 1. Tick `Final` in `fake-job-persist.md` (PR #88 merged as `b409334`).
- [x] 2. Tick `Final` in `chat-page.md` and note that real-app E2E stays with issue #85 and the
      missing Firebase/backend config.
- [x] 3. Run `flutter analyze` and `flutter test test/features/chat`.
- [x] Final: definition of done (AGENTS.md section 11) — docs-only diff in the chat lane.

## Shared-code proposals

None.

## Observed issues (not fixed)

- Issue #85 (shell wiring for chat/history/reminders/notifications), issue #81 (failed analysis
  still costs a scan), and the still-stubbed `backend/app/features/chat/services/notification_service.py`
  remain open in their owners' lanes.

## Progress log

- 2026-12-20: ticked the Final boxes in both chat task files after PR #84 (`2177b46`) and PR #88
  (`b409334`) merged into `develop`; analyze + chat tests pass.
