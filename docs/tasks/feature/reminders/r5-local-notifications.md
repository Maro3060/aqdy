# Task: reminders as local notifications on the phone

- **Branch:** `feature/reminders/r5-local-notifications`
- **Feature:** `reminders`
- **Dev:** MazenGomaa, on top of 8asmalaHesham's `feature/reminders/refresh-on-due`
- **Goal:** Reminders arrive on time while the Render server sleeps (#168), which fixes #132 item 1 and #133.

## Scope declaration

From `refresh-on-due` (8asmalaHesham): the scheduler, scheduling on create/edit/delete, upcoming/past by time,
next valid default time, bad key dates skipped, contract paging, chat titles in history + migration `d4e6f8a1b203`.

Added here:

- `lib/features/reminders/data/reminder_sync.dart` (new): resync and clear, moved out of `RemindersCubit`.
- `lib/features/reminders/data/reminder_scheduler.dart`: app language; a plugin failure no longer blocks saving.
- `lib/features/reminders/reminders_injection.dart`, `lib/main.dart`, `lib/app.dart`: resync at app start,
  sign-in, language change and chat delete; clear on sign-out.
- `lib/core/services/notifications/firebase_push_client.dart`: tap on a local notification that starts the app.
- `android/app/src/main/AndroidManifest.xml`: receivers and the boot permission the plugin needs.
- `backend/app/__init__.py`: the reminder loop no longer starts.
- `backend/app/features/reminders/services/reminders.py`: `sent` follows `remind_at`.
- Tests for the above; three tests from the merged branch fixed for the current `develop`.
- `docs/api-contract.md`, `docs/architecture.md`, `aqdy-spec.md`, `backend/README.md`: how reminders are shown.

## UI reference

None: no layout change.

## Steps / TODO

- [x] 1. Merge `refresh-on-due` and fix what broke against `develop`
- [x] 2. Tests, then the missing parts of #168
- [x] 3. Docs
- [x] Automatic checks: `pytest` 467 passed, `flutter analyze` clean, `flutter test` 936 passed, debug APK builds
- [ ] On an Android phone: reminder fires with the server asleep; tap opens the chat (app open, in the background,
      closed); edit moves it; delete and sign-out remove it; it survives a reboot

## Shared-code proposals

_None: applied directly, for the owners to review._

## Observed issues (not fixed)

- `services/dispatch.py`, `POST /internal/reminders/dispatch`, their tests and `REMINDERS_DISPATCH_SECRET` are now
  unused. Remove them in a follow-up PR.
