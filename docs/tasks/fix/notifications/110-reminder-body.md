# Task: Reminder notifications show the reminder-due body (#110)

- **Branch:** `fix/notifications/110-reminder-body`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** In the notifications feed, `reminder_due` items say the reminder is due instead of the
  analysis-ready text, with a new EN/AR string matching the push wording; `analysis_done` keeps
  `notificationReviewReady`.

## Scope declaration

- `lib/features/notifications/presentation/widgets/notification_item.dart` — switch `_bodyLine` on
  `item.type`.
- `lib/features/notifications/l10n/notifications_en.arb`,
  `lib/features/notifications/l10n/notifications_ar.arb` — add `notificationReminderDueBody`.
- `lib/features/notifications/l10n/generated/**` — regenerated with `tool/gen_l10n.sh`.
- `test/features/notifications/presentation/widgets/notification_item_test.dart` — body per type.
- `docs/tasks/fix/notifications/110-reminder-body.md` — this file.

Out of scope: `lib/app.dart`, `lib/core/**`, other features, packages.

## UI reference

None (existing notification card; body text only).

## Tests to write first

- [x] `analysis_done` body is `Your review of "<title>" is ready.`
- [x] `analysis_failed` body is the generic failed text
- [x] `reminder_due` body is `Your reminder "<title>" is due.`

## Steps / TODO

- [x] 1. Add EN/AR `notificationReminderDueBody` and regenerate l10n.
- [x] 2. Switch `_bodyLine` on `item.type`.
- [x] 3. Add body assertions to the three type tests.
- [x] 4. `flutter analyze --no-pub` + `flutter test`.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- A stale local `.dart_tool` after pulling `develop` made `google_sign_in` unresolved (21 auth
  analyzer errors). `flutter pub get` fixed it; `pubspec.lock` was unchanged.

## Progress log

- 2026-12-21: Added `notificationReminderDueBody` (EN/AR), regenerated l10n, switched `_bodyLine`,
  added per-type body tests. `flutter analyze --no-pub` clean; full suite 810 passed.
