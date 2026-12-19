# Task: N1 FCM service and device tokens

- **Branch:** `feature/notifications/n1-fcm-devices`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Implement the shared FCM service (`send_to_user`, `add_notification` at the exact
  `app.features.notifications.services.fcm` paths from `docs/architecture.md`) and the authenticated
  `/v1/devices` registration/removal endpoints from `docs/api-contract.md`.

## Scope declaration

Files I expect to create/edit (all inside the `notifications` lane):

- `backend/app/features/notifications/__init__.py`
- `backend/app/features/notifications/routes.py` (new)
- `backend/app/features/notifications/services/__init__.py` (new)
- `backend/app/features/notifications/services/fcm.py` (new)
- `backend/app/features/notifications/services/devices.py` (new)
- `backend/tests/features/notifications/test_device_routes.py` (new)
- `backend/tests/features/notifications/test_fcm_service.py` (new)
- `docs/tasks/feature/notifications/n1-fcm-devices.md` (this file)

Out of scope (explicitly not touching): `chat`/`reminders` callers and their mocked wrappers, N2
`/v1/notifications`, N3 Flutter notifications, backend core/config, migrations (the tables already
exist from B1), `requirements.txt`, `.env.example`, other features and protected paths.

## UI reference

None. N1 is backend FCM service and device endpoints only.

## Tests to write first

- [x] Device auth: unauthenticated `POST /v1/devices` and `DELETE /v1/devices/{token}` return `401
      unauthorized`.
- [x] Device validation: malformed body, unknown fields, missing/null/empty/whitespace/non-string/too-long
      token, and missing/invalid platform return `400 validation_failed` and write nothing.
- [x] `POST /v1/devices` creates the missing user row, stores the token/platform for the caller, returns
      `204` with an empty body, and is idempotent/updates platform for the same token.
- [x] `POST /v1/devices` moves an existing token from another user to the caller (the other user's
      remaining devices stay unchanged).
- [x] `DELETE /v1/devices/{token}` deletes only the caller's token; unknown tokens and another user's token
      return `204` and change nothing; percent-encoded tokens (including `/` and space) work.
- [x] `add_notification` inserts and commits a notification with a UUID id for the user/chat (and optional
      reminder), sets `read` false, and returns the UUID string.
- [x] `send_to_user` sends one multicast push to every device token of that user with the caller's data
      and optional visible `{title, body}` notification, using the shared Firebase app.
- [x] `send_to_user` sends nothing (and does not touch Firebase) when the user has no devices; handles
      data-only pushes (`notification=None`) and chunks over 500 tokens.
- [x] `pytest` in `backend/` passes (the DB tests run against `TEST_DATABASE_URL`; the known PGlite
      concurrency-only failure in `tests/features/me/test_me_limits.py` is documented below).

## Steps / TODO

Each step ends with: backend tests, tick here, commit, push.

- [x] 1. Draft this plan and add failing tests for the FCM service and device endpoints.
- [x] 2. Implement the notifications Blueprint, device service/routes and FCM service; pass tests.
- [x] 3. Final: definition of done (AGENTS.md section 11), update progress log, commit and push.

## Shared-code proposals

_None expected._ N1 uses the public `app.core.auth.firebase_app()` helper from D6 and the existing
`notifications`/`devices` tables from B1; no migration or protected file is needed.

## Observed issues (not fixed)

- Push notification localization ownership (D7) remains unresolved. `send_to_user` follows the documented
  signature and forwards the caller-supplied `notification: {"title": ..., "body": ...}`; callers are
  responsible for localized text until a shared decision is made.
- FCM sending needs `FIREBASE_CREDENTIALS` pointing at the service-account JSON. With it empty the shared
  Firebase app uses a no-op credential so token checks work, but pushes cannot be delivered. Local setup is
  documented in `docs/onboarding.md`; no shared config file is changed here.
- `chat` still calls its local mock `notification_service.py`; replacing that mock with the real shared
  functions belongs to the `chat` owner (N1 only supplies the shared functions). Likewise `reminders` R2
  will call them.
- Full local backend suite against the PGlite compatibility server: 236 passed, 1 failed. The only failure
  is the pre-existing environment-only concurrency test
  `tests/features/me/test_me_limits.py::test_two_concurrent_calls_with_one_use_left_only_one_passes`;
  excluding it gives 236 passed.

## Progress log

- 2026-12-19: Created branch `feature/notifications/n1-fcm-devices` from updated `develop` (`c1ca9da`) and
  drafted this plan.
- 2026-12-19: Added failing tests covering device auth/validation/registration/reassignment/deletion and
  the FCM shared functions; confirmed the FCM import failure and 21 device-route failures before
  implementation.
- 2026-12-19: Implemented the notifications Blueprint, `/v1/devices` routes, device service and shared
  `fcm.py` (`send_to_user`, `add_notification`). Focused tests: 28 passed. Full backend suite: 236 passed,
  1 failed (the known PGlite-only concurrency test in `tests/features/me/test_me_limits.py`).
- 2026-12-19: Final checks: `origin/develop...HEAD` diff is only the notifications backend lane and this
  task file; full suite excluding the PGlite-only concurrency test: 236 passed. No shared-code proposal
  needed; branch committed and pushed.
