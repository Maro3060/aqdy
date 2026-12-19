# Task: public Firebase Admin app helper (D6)

- **Branch:** `backend/firebase-app`
- **Feature:** backend core
- **Dev:** MazenGomaa
- **Goal:** Other backend features (first: notifications N1, FCM sending) get the shared Firebase Admin
  app from a public `app.core.auth.firebase_app()` instead of the private `_firebase_app()`. No behavior
  change. Answers decision D6 from the history/notifications plan.

## Scope declaration

- `backend/app/core/auth.py`: rename `_firebase_app()` to `firebase_app()`, and say in its docstring that
  features use it.
- `backend/tests/core/test_auth.py`: the existing test calls the new name; a new test proves one shared app.
- This file.

Out of scope: FCM code (N1, notifications feature), `docs/architecture.md` (can list the helper later).

## UI reference

None.

## Tests to write first

- [x] `firebase_app()` is public and returns the same app on every call (one shared app, not one per
  caller).

## Steps / TODO

Each step ends with: tests, tick here, commit, push.

- [x] 1. Task file + failing test.
- [x] 2. Rename `_firebase_app()` to `firebase_app()` and update its callers; `pytest` passes.
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None._ (`backend/app/core/**` is in MazenGomaa's lane.)

## Observed issues (not fixed)

- Without `FIREBASE_CREDENTIALS` the app uses a no-op credential: token checks work, but sending FCM
  pushes needs the service-account file set. N1 must document this for local runs.

## Progress log

- 2026-12-19: task file and test; rename.
