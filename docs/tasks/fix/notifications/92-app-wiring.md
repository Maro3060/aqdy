# Task: Let the composition root open chats from notification taps (#92)

- **Branch:** `fix/notifications/92-app-wiring`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Make issue #92's acceptance criteria hold end to end: `notificationsRoutes` and
  `NotificationsPage` expose `onOpenChat`, and the composition root passes
  `(chatId) => go(AppRoutes.chatFor(chatId))` so tapping a notification marks it read and opens the
  linked chat.
- **Status of the route work:** already on `develop` in `7057690`
  (`lib/features/notifications/notifications_routes.dart`,
  `lib/features/notifications/presentation/pages/notifications_page.dart`,
  `test/features/notifications/notifications_routes_test.dart`).

## Scope declaration

- `lib/app.dart` — protected (owner: `hh11909`); the one-line wiring below is proposed and included on
  this branch for `hh11909` to review and merge.
- `docs/tasks/fix/notifications/92-app-wiring.md` — this file.

Out of scope: any other feature, core, router, DI or package changes.

## Why `context.go` cannot be used here

`shellRoutes` is built in the `_AppState` field initializer, outside the `shellBuilder` closure, so no
`BuildContext` is in scope. The callback therefore navigates through the app's single router instance
(`_appRouter.router.go(...)`), which is equivalent to `context.go(...)`. The `late final` self-reference
inside the closure is valid because the closure runs after initialization.

## Tests

- [x] `notificationsRoutes` accepts `onOpenChat` (`test/features/notifications/notifications_routes_test.dart`)
- [x] Tapping a notification invokes `onOpenChat` with the notification's `chatId`
- [x] Notifications suite passes (42 tests)
- [x] Full Flutter suite passes (785 tests)
- [x] `flutter analyze --no-pub` clean

## Steps / TODO

- [x] 1. Verify the route/page/test changes and their tests on `develop` (`7057690`).
- [x] 2. Add the composition-root wiring for `hh11909` to review (proposal below).
- [x] 3. Verify with the wiring in place: analyze + tests.
- [ ] Final: `hh11909` reviews and merges this branch; then the issue closes once `develop` lands on `main`.

## Shared-code proposals

### Proposal: wire `notificationsRoutes(onOpenChat:)` in the composition root

- File: `lib/app.dart` (owner: `hh11909`)
- Why: `notificationsRoutes` is now a function taking `onOpenChat`; `develop` still spread it as a list
  (`not_iterable_spread`), and notification taps need to open `AppRoutes.chatFor(chatId)`.
- Applied on this branch (not pushed to `develop`) for `hh11909` to review and merge:

```diff
     shellRoutes: [
       ...chatRoutes,
       ...remindersRoutes,
-      ...notificationsRoutes,
+      ...notificationsRoutes(
+        onOpenChat: (chatId) => _appRouter.router.go(AppRoutes.chatFor(chatId)),
+      ),
       if (widget.settingsCubit != null && widget.themeModeCubit != null)
```

## Observed issues (not fixed)

- The route change `7057690` was pushed directly to `develop` instead of through a feature branch/PR,
  which left `develop` red (`lib/app.dart:106 not_iterable_spread`). This branch supplies the missing
  protected-file change for review; no further direct pushes to `develop`.

## Progress log

- 2026-12-20: Created `fix/notifications/92-app-wiring` from `develop`; applied the `lib/app.dart`
  wiring; `flutter analyze --no-pub` clean; notifications tests (42) and full Flutter suite (785) pass.
