# Task: show when there is no internet or the server is down

- **Branch:** `core/connection-banner`
- **Feature:** core (shared change)
- **Dev:** MazenGomaa
- **Goal:** One bar above every screen says "No internet connection" or "Can't reach the server", with Retry, and
  goes away by itself when the server answers again.

## Scope declaration

- New: `lib/core/network/connection_{cubit,interceptor,probe}.dart`, `lib/shared/widgets/connection_banner.dart`
- Changed: `lib/app.dart`, `lib/main.dart`, `lib/core/di/injection.dart`, `lib/core/l10n/**`, `docs/ui-design.md`
- Tests: `test/core/network/connection_cubit_test.dart`, `test/shared/widgets/connection_banner_test.dart`

No new package. Out of scope: the error texts inside each feature.

## How it works

- `GET /health` runs at startup, on resume, and after a request fails without an answer (or with 502/503/504).
- No answer: if the server's name can be looked up it is "server down", otherwise "no internet".
- While down it checks again every 10 seconds. Back online, a profile that failed to load is loaded again.
- Not covered: losing the connection while the app sits idle shows at the next request or resume.

## UI reference

Not in the frames; described in `docs/ui-design.md`, "Shared widgets", item 7.

## Steps / TODO

- [x] 1. Tests, then the cubit and interceptor
- [x] 2. Banner, EN/AR texts, wiring
- [ ] 3. Try it on a phone: airplane mode, then the server stopped

## Observed issues (not fixed)

- `develop` does not compile at `61150bf` (`notificationsRoutes` in `lib/app.dart`); #99 fixes it. CI on this
  branch stays red until #99 is merged.
