# Task: Wire real notifications for finished analyses (#104)

- **Branch:** `fix/chat/wire-real-notifications` (stacked on #93 `fix/chat/refund-failed-scan`)
- **Feature:** `chat`
- **Dev:** amr0khaled
- **Goal:** Replace mock `add_notification` and `send_to_user` in `chat` with lazy calls to `app.features.notifications.services.fcm`, and send localized EN/AR visible push text using `User.locale`.
- **Dependencies:** `app.features.notifications.services.fcm` (merged via N1).

## Scope Declaration
- `backend/app/features/chat/services/notification_service.py` — replace mock `add_notification` and `send_to_user` with lazy wrappers calling `app.features.notifications.services.fcm` (same pattern as `backend/app/features/reminders/services/notifications.py`).
- `backend/app/features/chat/services/__init__.py` — add EN/AR `_PUSH_TEXT` and `_push_message` helper, look up `User.locale` (fallback `"en"`), pass `notification=...` to `send_to_user`. Keep `analysis_done` / `analysis_failed` types and `data={"chat_id", "notification_id"}`.
- `backend/tests/features/chat/test_job_runner.py` — unit tests for `analysis_done`/`analysis_failed` feed call, EN/AR visible push text, missing user/locale fallback to `"en"`, and lazy wrapper forwarding.
- `backend/tests/features/chat/routes/test_job_flow_db.py` — DB flow test confirming finished analysis writes 1 unread `notifications` row (`type="analysis_done"`, `chat_id`, `read=False`) and sends visible push text.
- `docs/tasks/fix-chat-wire-real-notifications.md` — this file.

Out of scope:
- Editing `backend/app/features/notifications/**` or `backend/app/features/reminders/**`.
- Narrowing notification types for follow-ups (issue #104 asks to keep existing line behavior when swapping).

## Tests to Write First
- [x] `test_completed_job_sends_notification_en_and_fallback`
- [x] `test_completed_job_sends_notification_ar`
- [x] `test_failed_job_sends_notification_en_and_ar`
- [x] `test_notification_service_forwards_to_fcm`
- [x] `test_completed_analysis_creates_notification_row_in_db`

## Steps / TODO
- [x] 1. Write tests first in `test_job_runner.py` and `test_job_flow_db.py`
- [x] 2. Update `notification_service.py` with lazy imports to `fcm`
- [x] 3. Update `services/__init__.py` with `_PUSH_TEXT`, `_push_message`, `User.locale` lookup
- [x] 4. Run `pytest tests/features/chat tests/core -q` (143 passed, 8 skipped)
- [x] 5. Commit, push `fix/chat/wire-real-notifications`, open PR targeting `develop` (`Fixes #104`)

## Progress log
- 2026-12-20: Branched `fix/chat/wire-real-notifications` from `fix/chat/refund-failed-scan` (`c291dca`).
- 2026-12-20: Added TDD tests (4 unit tests failed before impl + 1 DB flow test), replaced mock `notification_service.py` with lazy `fcm` wrappers, added EN/AR `_PUSH_TEXT` + `_push_message` + `User.locale` lookup in `JobRunner.update_job_status`. `pytest tests/features/chat tests/core -q` → 143 passed, 8 skipped.
