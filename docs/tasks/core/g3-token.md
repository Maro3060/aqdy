# Task: G3 Firebase token interceptor

- **Branch:** `core/g3-token`
- **Feature:** `core`
- **Dev:** hh11909
- **Goal:** Attach the current Firebase ID token to Dio requests and retry once on a `401` with a force-refreshed token.

## Scope declaration

Files expected to change (all in the `hh11909` lane):

- `lib/core/network/firebase_id_token_provider.dart` (new)
- `lib/core/network/firebase_auth_interceptor.dart` (new)
- `lib/core/network/dio_factory.dart`
- `lib/core/di/injection.dart`
- `test/core/network/firebase_auth_interceptor_test.dart` (new)
- `test/core/network/dio_factory_test.dart`
- `test/core/di/injection_test.dart`
- `docs/tasks/core/g3-token.md`

Out of scope: packages, `ApiClient`, backend code, features, token storage/persistence, concurrent refresh
coalescing, logging tokens or bodies.

## Tests to write first

- [x] Token provider result adds `Authorization: Bearer <token>`; signed-out request has no header.
- [x] First `401` force-refreshes and retries once, preserving method, path, query, headers and body.
- [x] Marked retry skips normal token lookup so the fresh header stays intact.
- [x] Second `401`, non-`401` errors, missing refresh token, and refresh failure do not retry again.
- [x] `DioFactory` installs exactly one auth interceptor.
- [x] DI remains lazy and preserves the no-`BASE_URL` `StateError` without initializing Firebase first.

## Steps / TODO

Each step ends with checks, ticking this file, commit, and push.

- [x] 1. Add `IdTokenProvider`, Firebase implementation, and the Dio interceptor.
- [x] 2. Wire the interceptor in `DioFactory` and lazy DI, keeping existing tests green.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Onboarding: `android/app/google-services.json` is still missing; unit tests do not require it.
- `gh` is unavailable; open a draft PR only if requested.
- Untracked `devtools_options.yaml` existed before this task; left untouched.

## Progress log

- 2026-12-18: branch created from `develop` at `cae959f`; plan written (`94231ac`), pushed.
- 2026-12-18: tests written first and failed on missing provider/interceptor/constructor.
- 2026-12-18: implemented ID token provider, interceptor, factory wiring, and lazy DI. Focused tests
  passed (13) and `flutter analyze` clean; committed (`8e833f4`), pushed.
- 2026-12-18: final checks — `flutter test` passed (155), `flutter analyze` clean,
  `git diff --check` clean.
