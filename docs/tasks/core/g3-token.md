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

- [ ] Token provider result adds `Authorization: Bearer <token>`; signed-out request has no header.
- [ ] First `401` force-refreshes and retries once, preserving method, path, query, headers and body.
- [ ] Marked retry skips normal token lookup so the fresh header stays intact.
- [ ] Second `401`, non-`401` errors, missing refresh token, and refresh failure do not retry again.
- [ ] `DioFactory` installs exactly one auth interceptor.
- [ ] DI remains lazy and preserves the no-`BASE_URL` `StateError` without initializing Firebase first.

## Steps / TODO

Each step ends with checks, ticking this file, commit, and push.

- [ ] 1. Add `IdTokenProvider`, Firebase implementation, and the Dio interceptor.
- [ ] 2. Wire the interceptor in `DioFactory` and lazy DI, keeping existing tests green.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Onboarding: `android/app/google-services.json` is still missing; unit tests do not require it.
- `gh` is unavailable; open a draft PR only if requested.
- Untracked `devtools_options.yaml` existed before this task; left untouched.

## Progress log

- 2026-12-18: branch created from `develop` at `cae959f`; plan written.
