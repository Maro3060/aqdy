# Task: Unregister the device from pushes when signing out (#131 item 1)

- **Branch:** `fix/settings/unregister-push-on-signout`
- **Feature:** `settings`
- **Dev:** hh11909
- **Goal:** Settings sign-out goes through `PushService.signOut()` so the device token is deleted
  (`DELETE /v1/devices/{token}`) before Firebase signs the user out. A signed-out phone no longer
  receives that user's pushes.

## Scope declaration

Files I expect to create/edit:

- `lib/features/settings/data/datasources/firebase_account_auth.dart` — delegate `signOut()` to
  `PushService.signOut()`.
- `lib/features/settings/settings_injection.dart` — pass `getIt<PushService>()` to
  `FirebaseAccountAuth`.
- `test/features/settings/data/datasources/firebase_account_auth_test.dart` — NEW: sign-out unregisters
  the device token through `PushService` before Firebase sign-out.
- `test/features/settings/settings_injection_test.dart` — keep DI test passing.
- `docs/tasks/fix/settings/unregister-push-on-signout.md` — this file.

Out of scope (explicitly not touching):

- `lib/core/services/notifications/push_service.dart` — `PushService.signOut()` already deletes the
  token and signs out; it only needed a caller.
- Delete account — `DELETE /v1/me` deletes the user row and `devices.user_id` cascades, so the token
  is already removed server-side.
- Other features, backend, packages, contracts, generated l10n.

## UI reference

None (no screen or widget change).

## Tests to write first

- [x] `FirebaseAccountAuth.signOut()` deletes `/v1/devices/{token}` through `PushService` before the
      Firebase client signs out (event order `token`, `delete`, `signout`).
- [x] `FirebaseAccountAuth.signOut()` does not call Firebase sign-out directly (the fake auth throws
      if `signOut` is called on it).

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [x] 1. Write the failing `firebase_account_auth_test.dart`.
- [x] 2. Inject `PushService` into `FirebaseAccountAuth` and wire it in `settings_injection.dart`.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present before this task; left untouched and not
  committed.

## Progress log

- 2026-12-22: Branch created from `develop` (`f7f6a6a`), plan written.
- 2026-12-22: Added failing `firebase_account_auth_test.dart` (sign-out must delete the device token
  through `PushService` before Firebase sign-out). Wired `PushService` into `FirebaseAccountAuth` and
  `settings_injection.dart`. `flutter analyze` clean; `flutter test test/features/settings/` 68 passed.
