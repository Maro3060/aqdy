# Task: Fix notification card body text (#142)

- **Branch:** `fix/notifications/142-review`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Fix issue #142: a finished analysis with no title must not show "Analysis failed", and
  a failed analysis must not show "Analysis failed" as both its title and body.

## Scope declaration

Files I expect to create/edit (all inside `lib/features/notifications/`,
`test/features/notifications/`, or this file):

- `lib/features/notifications/presentation/widgets/notification_item.dart`
- `lib/features/notifications/l10n/notifications_en.arb`,
  `lib/features/notifications/l10n/notifications_ar.arb`
- `lib/features/notifications/l10n/generated/**` (regenerated only with `tool/gen_l10n.sh`)
- `test/features/notifications/presentation/widgets/notification_item_test.dart`
- `docs/tasks/fix/notifications/142-review.md` — this file

Out of scope: other features, shared/core files, backend, packages, contracts, generated l10n
(regenerated only with `tool/gen_l10n.sh`).

## UI reference

From `docs/ui-design.md`, section "Notifications":

- Frames looked at: `docs/ui/notifications-light.png`, `docs/ui/notifications-dark.png`
- Layout I will build: card per item keeps the type title line and one localized body line:
  - `analysis_done` with a title: `Your review of "{title}" is ready.`
  - `analysis_done` without a title: `Your review is ready.`
  - `reminder_due` with a name: `Your reminder "{title}" is due.`
  - `reminder_due` without a name: `Your reminder is due.`
  - `analysis_failed`: title `Analysis failed`, body `Open the chat to try again.` (no repeated
    title, no raw failure text).
- Skipped: no design/layout changes; same card structure, colors, icons and grouping.

## Tests to write first

- [x] `notification_item_test.dart`: `analysis_failed` without a title shows `Analysis failed` once
      and `Open the chat to try again.` as the body.
- [x] `notification_item_test.dart`: `analysis_done` without a title shows `Analysis ready` and
      `Your review is ready.` (never `Analysis failed`).
- [x] `notification_item_test.dart`: `reminder_due` without a title/name shows `Reminder` and
      `Your reminder is due.` (never `Analysis failed`).
- [x] `notification_item_test.dart`: Arabic fallbacks and failed body are localized.

## Steps / TODO

- [x] 1. Write failing widget tests for #142.
- [x] 2. Add EN/AR strings, regenerate l10n, implement per-type fallbacks and failed body.
- [x] 3. Final: `flutter analyze`, notifications tests, full Flutter tests; commit and push.

## Shared-code proposals

None.

## Observed issues (not fixed)

_None yet._

## Progress log

- 2026-12-22: Created branch `fix/notifications/142-review` from `origin/develop` (`c9f1f0a`) and
  drafted this plan from issue #142.
- 2026-12-22: Added failing widget tests for untitled `analysis_done` / `reminder_due` fallbacks,
  the `analysis_failed` body, and Arabic strings; confirmed they fail for the right reason.
- 2026-12-22: Added EN/AR fallback keys, changed the failed body to "Open the chat to try again.",
  regenerated notifications l10n, and made `_bodyLine` switch on type before falling back.
- 2026-12-22: Checks passed: `flutter analyze --no-pub` clean, `flutter test --no-pub` 870 passed,
  backend `pytest -q` 232 passed / 225 skipped (real-DB tests skipped, no `TEST_DATABASE_URL`).
