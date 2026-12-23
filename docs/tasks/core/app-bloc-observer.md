# Task: Add a payload-free AppBlocObserver (#157)

- **Branch:** `core/app-bloc-observer`
- **Feature:** `core` (logging)
- **Dev:** hh11909
- **Goal:** Install an app-wide `AppBlocObserver` outside production that logs Bloc/Cubit
  type names, event/state type names and error types + stack traces, never state/event/error
  payloads (which can contain contract text).

## Scope declaration

Files I expect to create/edit:

- `lib/core/logging/app_bloc_observer.dart` — NEW: observer with injectable log sink.
- `lib/bootstrap.dart` — install the observer when `AppConfig.enableLogging` is true.
- `test/core/logging/app_bloc_observer_test.dart` — NEW: payload-free logging tests.
- `docs/tasks/core/app-bloc-observer.md` — this file.

Out of scope: feature cubits/blocs, error message formatting, crash reporting, other packages.

## UI reference

None (no screen or widget change).

## Tests to write first

- [x] `onEvent` logs the Bloc type and event type name.
- [x] `onChange` logs the Bloc/Cubit type and the state type transition.
- [x] `onError` logs the Bloc/Cubit type and error type plus the stack trace.
- [x] Secret payload text in state, event and error messages never appears in the log.

## Steps / TODO

Each step ends with: format + analyze + tests, tick here, commit, push.

- [x] 1. Write the failing observer tests.
- [x] 2. Add `AppBlocObserver` and install it from `bootstrap.dart` when
      `AppConfig.enableLogging` is true.
- [x] 3. Run `flutter analyze` and the test suite.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None yet._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present before this task; left untouched.

## Progress log

- 2026-12-22: Branch created from `develop` (`6aaa4ac`), plan written.
- 2026-12-22: Added `AppBlocObserver` with injectable log sink; wired into `bootstrap.dart` only when `AppConfig.enableLogging` is true. `flutter analyze --no-pub` clean; `flutter test --no-pub` 887 passed.

