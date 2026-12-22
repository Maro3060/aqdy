# Task: Defer notification permission prompt until after first frame (#131 item 10)

- **Branch:** `core/push-permission-after-frame`
- **Feature:** `core` (notifications)
- **Dev:** hh11909
- **Goal:** Separate push setup (no permission prompt) from permission requesting. `PushService.start()` still runs before `runApp` so listeners and cold-start tap capture are ready; `requestPermission()` is scheduled after the first frame so the first screen is visible before the iOS/Android permission dialog appears.

## Scope declaration

Files I expect to create/edit:

- `lib/core/services/notifications/push_service.dart` — add `requestPermission()` to `PushClient` interface and `PushService`.
- `lib/core/services/notifications/firebase_push_client.dart` — `initialize()` without prompting; add `requestPermission()`.
- `lib/bootstrap.dart` — schedule `requestPermission()` after the first frame via `addPostFrameCallback`.
- `test/core/services/notifications/push_service_test.dart` — `start()` does not request permission; `requestPermission()` delegates and swallows errors.
- `test/features/settings/data/datasources/firebase_account_auth_test.dart` — add `requestPermission` to `_FakePushClient`.
- `docs/tasks/core/push-permission-after-frame.md` — this file.

Out of scope (explicitly not touching):

- Cold-start initial tap capture (`_initialTap`, `getInitialMessage`) stays in `initialize()`.
- `PushService.signOut()` and device registration unchanged.

## UI reference

None.

## Tests to write first

- [ ] `push_service_test.dart`: `start()` calls `client.initialize()` but not `requestPermission`.
- [ ] `push_service_test.dart`: `service.requestPermission()` delegates once; client failure is swallowed.
- [ ] `push_service_test.dart`: `_FakePushClient` gains `requestPermission` tracking + `requestPermissionCalls`.
- [ ] `firebase_account_auth_test.dart`: `_FakePushClient` gains `requestPermission` method.
- [ ] Widget test (bootstrap helper): permission not requested before first frame; requested once after `tester.pump()`.

## Steps / TODO

Each step ends with: analyze + tests, tick here, commit, push.

- [ ] 1. Write failing tests (permission not requested at start; delegates on requestPermission).
- [ ] 2. Add `requestPermission` to `PushClient`, `PushService`, `FirebasePushClient` (no prompt in `initialize()`).
- [ ] 3. Schedule `requestPermission()` after first frame in `bootstrap.dart`.
- [ ] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

_None._

## Observed issues (not fixed)

- Untracked `devtools_options.yaml` was already present on `develop`; left untouched.
- iOS push actually works only once item 8 (bundle ID + entitlement) is done.

## Progress log

- 2026-12-22: Branched `core/push-permission-after-frame` from `develop` (`c37f36d`); plan written.