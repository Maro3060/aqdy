# Task: G5 packages and push groundwork

- **Branch:** `core/g5-packages`
- **Feature:** `core`
- **Dev:** hh11909
- **Goal:** Add file-picking, camera/gallery and Markdown packages; show FCM pushes while foregrounded; and register/remove FCM device tokens as `docs/api-contract.md` defines.

Package note: `flutter_markdown` is discontinued, so G5 uses its maintained replacement, `flutter_markdown_plus`.

## Scope declaration

Files expected to create/edit (all in the `hh11909` lane):

- `pubspec.yaml`, `pubspec.lock`
- `lib/core/services/notifications/push_service.dart` (new)
- `lib/core/services/notifications/firebase_push_client.dart` (new)
- `lib/core/di/injection.dart`
- `lib/bootstrap.dart`
- `test/core/services/notifications/push_service_test.dart` (new)
- `test/core/services/notifications/firebase_push_client_test.dart` (new)
- `test/core/di/injection_test.dart`
- `docs/tasks/core/g5-packages.md`

Out of scope (explicitly not touching): chat UI, attachment MIME/upload logic, Markdown widgets, notification feed/navigation, local reminder alarms, G6 design, backend/features, generated files, `android/`, `ios/`, and other platform runners. Stop and ask if a package needs native runner edits.

## UI reference

None. G5 adds no screen or widget.

## Tests to write first

- [x] Signed-in startup/login posts exact token + platform body.
- [x] Token refresh posts while signed in; no request while signed out.
- [x] Null/empty token, unsupported platform, and no-backend cases send no request and do not resolve `ApiClient`.
- [x] Calling `start()` twice does not duplicate listeners/registrations.
- [x] API/plugin listener failures do not escape as unhandled async errors.
- [x] Logout DELETE path/body and call order are correct; logout still happens on failure.
- [x] Visible foreground messages display once with unchanged Arabic/data; data-only messages do not display.
- [x] Valid local tap payload emits data; malformed JSON is ignored; no navigation occurs.
- [x] `dispose()` stops listener work.
- [x] DI registration stays lazy and existing no-`BASE_URL` tests pass.

## Steps / TODO

Each step ends with focused checks, ticking this file, commit, and push.

- [x] 1. Add the approved packages and commit the task plan.
- [x] 2. Add failing service tests for registration, logout, foreground display, taps and disposal.
- [x] 3. Implement `push_service.dart`; pass focused tests and `flutter analyze`.
- [x] 4. Implement `firebase_push_client.dart`, lazy DI and bootstrap startup; pass core tests.
- [x] 5. Final: definition of done (AGENTS.md section 11) and full test suite.

## Shared-code proposals

_None expected. G5 explicitly authorizes the package changes. Stop if feature, backend or native-runner edits become necessary._

## Observed issues (not fixed)

- `/v1/devices` is not live on `develop` yet (N1); integration is tested against the contract with fakes.
- There is no sign-out UI yet; S1 will consume `PushService.signOut()` later.
- Pre-existing untracked `devtools_options.yaml` is left untouched.
- `gh` is unavailable; open a draft PR only if requested.

## Progress log

- 2026-12-18: branch created from `develop` (`980a6ff`); task plan written.
- 2026-12-18: added `file_picker`, `image_picker`, `flutter_local_notifications`, and maintained
  `flutter_markdown_plus` (the requested `flutter_markdown` is discontinued); analyze clean.
- 2026-12-18: added failing tests for push registration, sign-out ordering, foreground display, taps,
  payload decoding and disposal.
- 2026-12-18: implemented `PushService`; 15 focused tests pass and targeted analysis is clean.
- 2026-12-18: implemented the Firebase/local-notification adapter, lazy DI and bootstrap startup; 18 focused
  notification tests, 120 core tests and targeted analysis pass.
