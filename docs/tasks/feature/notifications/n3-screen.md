# Task: N3 notifications screen

- **Branch:** `feature/notifications/n3-screen`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Build the Flutter Notifications screen (feed list, mark read, mark all read, type filter chips, day groups, tap-to-open-chat) on a fake notifications data source, matching `docs/ui-design.md` "Notifications". Real push handling is gated on G5 (not merged).

## Scope declaration

Files I expect to create/edit (all inside `lib/features/notifications/`, `test/features/notifications/`, or this file):

- `lib/features/notifications/**` — fake data source, DTOs, entities, repository, Cubit, widgets, screen, routes, injection, l10n
- `test/features/notifications/**` — widget and unit tests
- `docs/tasks/feature/notifications/n3-screen.md` — this task file

Out of scope (explicitly not touching):

- `lib/app.dart`, `lib/bootstrap.dart`, core DI/router/theme (protected — propose wiring instead)
- `lib/shared/**`, `test/helpers/**`
- `lib/features/chat/**`, `lib/features/history/**` (other features — never import)
- `pubspec.*`, generated localization files (hand-edited)
- Push token registration, foreground/background handling (gated on G5)

## UI reference

From `docs/ui-design.md`, section "Notifications":

- Frames looked at: `docs/ui/notifications-light.png`, `docs/ui/notifications-dark.png`
- Layout I will build:
  1. Shell screen titled "Notifications" (menu + avatar in header — header/avatar are shared composition-root concerns)
  2. "Mark all read" text button at the end (`POST /v1/notifications/read-all`)
  3. Filter chips: All / Analyses / Reminders (client-side by `type`; no counts; server list paged)
  4. Day group labels ("Today", "Earlier")
  5. Card per item: start border by type (`analysis_done` primary, `analysis_failed` error, `reminder_due` tertiary), type icon, localized title line from `type`, unread dot, relative `created_at`, one localized body line with contract/reminder `title` (failed analysis: generic text, no title)
  6. Tap: mark read and open chat by `chat_id` through callback/route interface
  7. Loading, error, empty, populated states; pagination; unread count; mark-one-read; read-all
- Skipped (from Skip list and "Differences on every screen"):
  - In-page push banner card, fourth "Sys..." filter chip, invented notification types/titles
  - Tag pills, per-card action buttons ("Download PDF", "View contract", etc.), "Live Push Dispatch" card, bottom nav
  - "Notifications & Alerts" heading and its dot (header has the title)
  - Frame card titles and long body texts not backed by the contract

## Tests to write first

- [ ] Feed states: loading, error, empty, populated
- [ ] Pagination (cursor) without duplicates/skips
- [ ] Unread count
- [ ] Mark one read (204 + list removal / dot update)
- [ ] Mark all read (204 + all dots cleared)
- [ ] Localized text per type (analysis_done / analysis_failed / reminder_due)
- [ ] Null failure title / generic failed text
- [ ] Reminder notification with reminder metadata
- [ ] Tap callback/navigation interface (never import chat)
- [ ] English/Arabic, RTL, light/dark
- [ ] No real FCM in tests

## Steps / TODO

Each step ends with: `flutter analyze` + `flutter test test/features/notifications/`, tick here, commit, push.

- [ ] 1. Create branch and task file from template; read `docs/ui-design.md` Notifications section and frames
- [ ] 2. Write failing widget/unit tests for notifications Cubit and widgets
- [ ] 3. Implement fake notifications data source + DTOs + entities + repository
- [ ] 4. Implement Cubit with sealed Equatable states (loading/error/empty/populated)
- [ ] 5. Implement notification cards, day groups, filter chips, mark read / mark all read
- [ ] 6. Implement screen shell with loading/error/empty/populated states and pagination
- [ ] 7. Add EN/AR ARBs, generate with `tool/gen_l10n.sh`, use `context.notificationsL10n`
- [ ] 8. Expose feature route list/factory for `AppRoutes.notifications` (G1-compatible)
- [ ] 9. Write composition-root route wiring proposal for `lib/app.dart` (do not edit)
- [ ] 10. Final: definition of done (AGENTS.md section 11); `flutter analyze` clean; feature tests pass

## Shared-code proposals

### Proposal: wire notifications routes into `lib/app.dart`

- File: `lib/app.dart`
- Why: N3 needs its routes registered in `shellRoutes` and the drawer's `onNotifications` callback wired to `AppRoutes.notifications`. `app.dart` is protected.
- The notifications feature exposes a public route factory; the composition root passes it to `AppShell(shellRoutes: ...)` and wires `onNotifications`.
- Exact diff to be proposed to hh11909 in the PR description.

### Proposal: G5 push integration (deferred)

- Token registration after login/refresh, token deletion on logout, foreground local notification, background/cold-start tap handling all require G5 (not merged). Write the proposal and stop only that dependent part until G5 lands.

## Observed issues (not fixed)

- `lib/core/l10n/l10n.dart` was modified by the H2 branch on a protected path; not part of N3. Reported, not touched.
- N2 is not yet merged to `develop`; N3 UI can proceed on a fake data source per the roadmap.

## Progress log

- 2026-12-19: Created branch `feature/notifications/n3-screen` from `develop` (`363ee20`); drafted this task file.