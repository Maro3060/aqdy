# Task: Drawer shows the email instead of the name after saving the profile

- **Branch:** `fix/auth/drawer-name-after-profile`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** Fix #132 item 2 / #131 item 6. After a first Google sign-in + "Complete profile", or after
  sign-up, the drawer shows the email until Settings reloads, because the profile was loaded at
  sign-in, before the name was saved.

## Scope declaration

- `lib/features/auth/auth_session.dart`: `profileSaved()` notifies listeners.
- `lib/features/auth/presentation/cubit/complete_profile_cubit.dart`,
  `lib/features/auth/presentation/cubit/sign_up_cubit.dart`: call `onProfileSaved` after a successful save.
- `lib/features/auth/auth_injection.dart`: pass `AuthSession.profileSaved` to both cubits.
- `test/features/auth/auth_session_test.dart`, `test/features/auth/presentation/cubit/*_test.dart`.
- This file.

Out of scope: `lib/app.dart` (hh11909). No change is needed there: `_onAuthChanged` already calls
`SettingsCubit.load()` whenever `AuthSession` notifies while signed in, and `load()` keeps only the newest
GET, so the reload after the save wins over the one started at sign-in.

## UI reference

None (no layout change).

## Tests to write first

- [x] `AuthSession.profileSaved()` notifies listeners and keeps the signed-in state.
- [x] `CompleteProfileCubit` calls `onProfileSaved` once on a successful save, never on invalid fields or a
      failed save.
- [x] `SignUpCubit` calls it once after the profile is saved, not when sign-up or the save fails, and once
      after a successful retry.

## Steps / TODO

- [x] 1. Write the failing tests.
- [x] 2. Add `AuthSession.profileSaved()`, the cubit callbacks and the DI wiring.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

_None._

## Progress log

- 2026-12-22: Tests written and failing (missing API), then implemented; auth tests pass, analyze clean
  for `lib/features/auth` and `test/features/auth`.
