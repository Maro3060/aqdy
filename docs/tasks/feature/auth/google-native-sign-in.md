# Task: native Google sign-in on Android

- **Branch:** `feature/auth/google-native-sign-in`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** Google sign-in on Android uses the phone's account picker instead of a Chrome page. In the release
  build the page stopped with "Unable to process request due to missing initial state", so nobody could finish
  signing in or up with Google. Email and password were not affected.

## Scope declaration

- `lib/features/auth/data/repositories/firebase_auth_repository.dart`, `lib/features/auth/auth_injection.dart`
- `test/features/auth/data/firebase_auth_repository_test.dart`
- Shared: `pubspec.yaml`, `pubspec.lock` (new package `google_sign_in`)

Out of scope: iOS. The native picker needs a URL scheme in `Info.plist`, so iOS keeps `signInWithProvider`.

## UI reference

None: the button and the screens do not change.

## Tests

- [x] The Google ID token signs in to Firebase, with no browser call
- [x] The plugin is initialized once
- [x] A closed picker is `cancelled`; any other picker error or a missing token is `unknown`
- [x] Without the picker (iOS) the provider flow is still used

## Steps / TODO

- [x] 1. Add `google_sign_in`
- [x] 2. Tests, then the repository and DI change
- [ ] 3. Sign in with Google on a real phone with a release build

## Shared-code proposals

`google_sign_in: ^7.2.0` in `pubspec.yaml`, applied on this branch.

## Setup note

The signing key's SHA-1 must be registered in Firebase, and `google-services.json` must hold the web OAuth client
(`client_type: 3`). With a wrong SHA-1 the picker closes and is reported as cancelled, so no error is shown.

## Observed issues (not fixed)

- `develop` does not compile at `61150bf` (`notificationsRoutes` in `lib/app.dart`); #99 fixes it. CI on this
  branch stays red until #99 is merged.
