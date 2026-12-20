# Task: Wire merged features into the composition root

- **Branch:** `core/composition-root`
- **Feature:** `core` (Flutter groundwork)
- **Dev:** hh11909
- **Goal:** Make the merged chat, reminders, notifications and history features reachable in the running app by registering their dependencies in `bootstrap.dart` and their routes/drawer slots in `app.dart`.

## Scope declaration

Files to create/edit (all in the `hh11909` lane except the root app test, which is updated only to supply the new feature dependencies):

- `lib/app.dart` - pass `HistoryDrawer` and drawer callbacks to `AppShell`; compose `chatRoutes`, `remindersRoutes` and `notificationsRoutes` with the existing shell routes.
- `lib/bootstrap.dart` - register chat, history, notifications and reminders dependencies (and expose the complete feature registration helper for tests).
- `test/core/app_wiring_test.dart` - app-level coverage that signed-in users reach chat, history, reminders and notifications.
- `test/core/bootstrap_composition_test.dart` - verify the composition helper registers every feature.
- `test/helpers/fake_feature_dependencies.dart` - shared fake feature registrations for app tests.
- `test/widget_test.dart` - existing app test gets the new feature dependencies; assertions unchanged.
- `test/features/settings/presentation/pages/settings_app_wiring_test.dart` - existing app harness gets the new feature dependencies.
- `test/features/subscription/presentation/pages/subscription_app_wiring_test.dart` - existing app harness gets the new feature dependencies.
- `docs/tasks/core/composition-root.md` - this task file.

Out of scope (explicitly not touching):

- `lib/features/**` and `test/features/{auth,chat,history,notifications,reminders}/**` (feature code is already complete).
- `lib/main.dart`, router, DI core, theme, l10n, `pubspec.*`.
- The notifications route still passes a no-op `onOpenChat`; changing that belongs to the notifications feature owner and is recorded under Observed issues.

## UI reference

None - composition-root wiring only; no screen or widget layout changes.

## Tests to write first

- [x] App starts signed in on the chat screen, opens the drawer with the history section, and navigates to notifications and reminders.
- [x] Tapping a history item opens `/chat/:id` and renders the chat error card (not the unknown-route screen) when the fake chat is missing.
- [x] Bootstrap: `registerFeatureDependencies` registers auth, chat, history, notifications, reminders, settings and subscription.
- [x] Existing app-level settings/subscription/widget tests keep passing with the composed features registered.

## Steps / TODO

Each step ends with analyze + tests, tick here, commit, push.

- [x] 1. Create branch and task file from template; record plan and baseline.
- [x] 2. Add app wiring tests (red) and update existing app test harnesses for feature dependencies.
- [x] 3. Wire `lib/app.dart` and `lib/bootstrap.dart`; add bootstrap composition test; run checks.
- [x] Final: definition of done (AGENTS.md section 11): analyze clean, full tests pass, ARB check valid, diff only in lane, task file updated.

## Shared-code proposals

_None - all changed files are in the `hh11909` lane._

## Observed issues (not fixed)

- `lib/features/notifications/notifications_routes.dart` still passes a no-op `onOpenChat` to `NotificationsPage`; tapping a notification marks it read but does not open the chat. The notifications owner should accept/provide a chat navigation callback (e.g. a route factory taking `onOpenChat`) so the composition root can pass `context.go(AppRoutes.chatFor(chatId))` without editing feature code.
- `lib/features/chat/presentation/pages/chat_page.dart` bottom navigation callbacks (`onHistory`, `onRemindMe`, `onSettings`) are not supplied by `chatRoutes`; in-shell navigation works through the drawer, but the chat bottom bar is not wired yet. This belongs to the chat feature route owner.
- `HistoryDrawer` creates a new `HistoryCubit` per shell rebuild if the shell rebuilds; search/filter state can reset. Follow-up for the history drawer if it shows up in testing.

## Progress log

- 2026-12-20: Branched `core/composition-root` from `develop` (`82d94ba`). Drafted this plan.
- 2026-12-20: Added app wiring tests first (failed on missing chat route/history/nav), shared fake feature dependency helper, and bootstrap composition test.
- 2026-12-20: Wired `HistoryDrawer` and drawer callbacks plus chat/reminders/notifications routes in `lib/app.dart`; added `registerFeatureDependencies` and all missing registrations in `lib/bootstrap.dart`; updated existing app test harnesses for the composed shell.
- 2026-12-20: Verification: `flutter analyze --no-pub` clean, `flutter test --no-pub` all 783 tests pass, `tool/gen_l10n.sh --check` valid for all features. `devtools_options.yaml` left untouched.
