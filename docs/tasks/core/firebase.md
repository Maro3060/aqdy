# Task: Add Firebase (core, auth, messaging)

- **Branch:** `core/firebase`
- **Feature:** shared groundwork (protected paths, approved by the dev for this PR)
- **Dev:** Mazen
- **Goal:** the app starts Firebase on launch (Android), and the Firebase packages the auth and
  notifications features need are already in `pubspec.yaml`. No feature code.

## Scope declaration

- `pubspec.yaml`, `pubspec.lock`: add `firebase_core`, `firebase_auth`, `firebase_messaging`
- `lib/bootstrap.dart`: `await Firebase.initializeApp()` before DI
- `android/settings.gradle.kts`, `android/app/build.gradle.kts`: Google services Gradle plugin
- `.gitignore`: ignore real Firebase config files, un-ignore `.env.example`
- `.github/workflows/release.yml`: write `google-services.json` from secret `GOOGLE_SERVICES_JSON`
- `AGENTS.md` (section 0.1) + `docs/onboarding.md`: first-run setup every agent does with the dev
  (tools, Flutter, Firebase fingerprints for the admin, backend + personal Supabase/Gemini)

Out of scope: iOS setup, sign-in flows, push handling, notification permissions (feature lanes).

## Config files (not in git)

Firebase project: `aqdyy-27` (team account). Real config files are shared privately between devs and
placed by hand; they are git-ignored:

- `android/app/google-services.json` (Android, needed to build)
- `ios/Runner/GoogleService-Info.plist` (iOS, not set up yet)
- service-account JSON for the backend (FCM sending), backend devs only

Google sign-in on Android: each dev sends their debug SHA-1 to the Firebase admin, who adds it and
re-shares `google-services.json`:

```
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

## Steps / TODO

- [x] 1. Ignore rules + place config locally
- [x] 2. Add packages
- [x] 3. Gradle plugin + `Firebase.initializeApp()` in bootstrap
- [x] 4. Release workflow writes `google-services.json` from a secret
- [x] 5. Verify: analyze clean, all tests pass, Android debug build
- [x] 6. Onboarding doc + AGENTS.md first-run check (owner request)
- [ ] Final: PR to `develop` (hh11909 merges)

## Follow-ups (outside this PR)

- Repo admin: add secret `GOOGLE_SERVICES_JSON` (whole file) before the next release build.
- iOS: register the iOS app, add `GoogleService-Info.plist` to the Runner target (needs a Mac).
- Each dev: send debug SHA-1 for Google sign-in.

## Observed issues (not fixed)

- `flutter pub outdated`: 13 packages have newer, constraint-incompatible versions.
