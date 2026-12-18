# Task: G1 router + app shell

- **Branch:** `core/g1-router`
- **Feature:** `core`
- **Dev:** hh11909
- **Goal:** Add `go_router` to the app, give every feature one route list that core composes, and replace
  the counter demo with the app shell that hosts the history drawer slot.

## Scope declaration

Files I expect to create/edit (all in the `hh11909` lane):

- `pubspec.yaml`, `pubspec.lock` — `go_router` only.
- `lib/core/router/app_routes.dart`, `lib/core/router/app_router.dart`
- `lib/shared/widgets/app_shell.dart`, `lib/shared/widgets/app_drawer.dart`
- `lib/core/l10n/shared_en.arb`, `lib/core/l10n/shared_ar.arb` (+ generated output via `tool/gen_l10n.sh`)
- `lib/app.dart`
- `test/core/router/app_router_test.dart`, `test/shared/widgets/app_shell_test.dart`, `test/widget_test.dart`
- `docs/tasks/core/g1-router.md`

Out of scope (explicitly not touching): feature folders (`lib/features/**`), feature business logic or real
screens, G2 themes, `lib/core/locale/**`, `lib/core/di/**`, `lib/bootstrap.dart`, `lib/main.dart`, the
temporary preview's bottom navigation, backend paths.

## Tests to write first

- [x] Route paths are unique and non-empty; chat path encodes its id.
- [x] Standalone and shell route lists compose into one router.
- [x] Initial route, chat deep link and unknown route resolve as defined.
- [x] App shell renders header, body and the injected drawer; the drawer opens.
- [x] Drawer slots (history, profile footer) are optional and safe when missing.
- [x] New chat / notifications / reminders / settings callbacks fire.
- [x] Shell renders in Arabic RTL.
- [x] Root app starts on the initial route and still follows `LocaleCubit`.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Add `go_router`; write `AppRoutes` + `AppRouter` with tests.
- [x] 2. Write `AppShell` + `AppDrawer` with tests; add EN/AR shell strings.
- [x] 3. Wire `MaterialApp.router` in `lib/app.dart`; replace the counter test.
- [x] Final: definition of done (AGENTS.md section 11) — checks passed, committed and pushed.

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- `bootstrap.dart` awaits `LocaleCubit.load()`; a `CacheException` there can block startup, and
  `LocaleCubit.toggle()` changes state before the write completes. Locale storage hardening is a separate
  task.
- Untracked `devtools_options.yaml` exists in the working tree; left untouched.
- On Windows, `tool/gen_l10n.sh` picks the Microsoft Store `python3` stub over a real Python and the ARB
  validation fails. Worked around locally with a `python3` shim on `PATH`; the script itself was not
  changed.

## Progress log

- 2026-12-18: branch created from `develop` (`ee927b6`); plan written.
- 2026-12-18: Checkpoint 1 — `go_router 18.2.1` added; `AppRoutes` + `AppRouter` + 7 tests.
- 2026-12-18: Checkpoint 2 — `AppShell` + `AppDrawer` + 5 tests; 7 shared EN/AR strings generated.
- 2026-12-18: Checkpoint 3 — `App` uses `MaterialApp.router`; counter demo removed; root tests updated.
- 2026-12-18: Final checks — `flutter test --no-pub` 141 passed, `flutter analyze --no-pub` clean,
  `git diff --check` clean. Commits `3d1987c`, `bcdf69f`, `ce1e57e`, `d90c4d7`; branch pushed.
