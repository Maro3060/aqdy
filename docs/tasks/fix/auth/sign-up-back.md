# Task: The system back button on sign up closes the app

- **Branch:** `fix/auth/sign-up-back`
- **Feature:** `auth`
- **Dev:** MazenGomaa
- **Goal:** Android's back button on the sign-up screen returns to login. Found while testing v1.0.1: login
  opens sign up with `context.go`, so there is nothing to pop and the app closes.

## Scope declaration

- `lib/features/auth/presentation/pages/sign_up_page.dart`: a `PopScope` that calls `onGoToLogin`.
- `test/features/auth/presentation/pages/sign_up_page_test.dart`
- This file.

## UI reference

None (no layout change).

## Tests to write first

- [x] The system back button on sign up goes to login and does not leave the app.

## Steps / TODO

- [x] 1. Write the failing test.
- [x] 2. Add the `PopScope`.
- [x] 3. Check through the real `AppRouter` in a temporary test: with the fix the app tells Android it handles
      back and shows login; without it, it does not. Not checked on a phone or emulator.
- [x] Final: definition of done (AGENTS.md section 11).

## Shared-code proposals

### Proposal: show the real app version in Settings (for hh11909)

- Files: `pubspec.yaml`, `lib/features/settings/**`, `test/features/settings/**`
- Why: Settings always shows "Version 1.0.0", also in release 1.0.1. The number is fixed text in the ARB files,
  while `release.yml` sets the real one with `--build-name`.
- Not applied or tested. After it: run `flutter pub get` and `tool/gen_l10n.sh`; the page test needs
  `PackageInfo.setMockInitialValues(...)`.

```diff
--- pubspec.yaml (dependencies)
+  package_info_plus: ^10.2.2

--- lib/features/settings/l10n/settings_en.arb
-  "versionLabel": "Version 1.0.0",
+  "versionLabel": "Version {version}",
   "@versionLabel": {
-    "description": "App version shown in the settings footer."
+    "description": "App version shown in the settings footer.",
+    "placeholders": { "version": { "type": "String" } }
   }

--- lib/features/settings/l10n/settings_ar.arb
-  "versionLabel": "الإصدار 1.0.0",
+  "versionLabel": "الإصدار {version}",
   "@versionLabel": {
-    "description": "إصدار التطبيق الظاهر في تذييل الإعدادات."
+    "description": "إصدار التطبيق الظاهر في تذييل الإعدادات.",
+    "placeholders": { "version": { "type": "String" } }
   }

--- lib/features/settings/presentation/pages/settings_page.dart
+import 'package:package_info_plus/package_info_plus.dart';
+
+final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

-            child: Text(
-              l10n.versionLabel,
-              style: theme.textTheme.bodySmall?.copyWith(
-                color: colors.onSurfaceVariant,
+            child: FutureBuilder(
+              future: _packageInfo,
+              builder: (context, snapshot) => Text(
+                snapshot.hasData
+                    ? l10n.versionLabel(snapshot.data!.version)
+                    : '',
+                style: theme.textTheme.bodySmall?.copyWith(
+                  color: colors.onSurfaceVariant,
+                ),
               ),
             ),
```

## Observed issues (not fixed)

The version label, see the proposal above.
