# Task: Raise the API receive timeout for Render wake-ups (#131 item 5)

- **Branch:** `core/receive-timeout`
- **Feature:** `core` (Flutter groundwork)
- **Dev:** hh11909
- **Goal:** Regular API requests wait long enough for a Render free-tier wake-up (observed 62.6 s) instead of timing out at 60 s, while SSE streams keep no receive timeout.

## Scope declaration

Files I expect to create/edit:

- `lib/core/network/dio_factory.dart` — raise `receiveTimeout` from 60 s to 120 s.
- `test/core/network/dio_factory_test.dart` — expect the new timeout.
- `docs/tasks/core/receive-timeout.md` — this file.

Out of scope (explicitly not touching):

- `SseReader` (`receiveTimeout: Duration.zero` already overrides the default).
- `ConnectionProbe` 10 s health check / connection banner.
- `connectTimeout` and `sendTimeout`; chat upload `sendTimeout` override.

## UI reference

None.

## Tests to write first

- [x] `DioFactory` creates Dio with `receiveTimeout: Duration(seconds: 120)` while keeping connect (15 s) and send (30 s) timeouts.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Update the timeout expectation and confirm the test fails on 60 s.
- [x] 2. Raise `receiveTimeout` to 120 s in `DioFactory`.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.

## Progress log

- 2026-12-22: Branched `core/receive-timeout` from `develop` (`c37f36d`); plan written.
