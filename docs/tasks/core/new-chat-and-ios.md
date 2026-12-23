# Task: New chat on the home screen, and the iOS project setup

- **Branch:** `core/new-chat-and-ios`
- **Feature:** Flutter groundwork + `chat`
- **Dev:** MazenGomaa (hh11909's and Maro3060's lanes)
- **Goal:** Fix the two open items of #131: "New chat" does nothing on the home screen (item 2), and the iOS
  project is not set up (item 8).

## Scope declaration

- `lib/app.dart`: every New chat passes a new `extra` to the chat route.
- `lib/features/chat/chat_routes.dart`: the chat route is keyed by that `extra`, so it starts over.
- `test/core/app_wiring_test.dart`: the test.
- `ios/Runner.xcodeproj/project.pbxproj`: bundle id `com.noteam.aqdy` (same as Android) and the entitlements file.
- `ios/Runner/Runner.entitlements` (new): push entitlement.
- `ios/Runner/Info.plist`: camera and photo library usage texts.
- `ios/Runner/AppDelegate.swift`: notification delegate, required by `flutter_local_notifications`.
- This file.

## UI reference

None: no layout change.

## Tests to write first

- [x] New chat on the home screen clears the chat, twice in a row; a router refresh keeps the chat.

## Steps / TODO

- [x] 1. Test (fails first), then the New chat fix
- [x] 2. iOS project files
- [x] Final: definition of done (AGENTS.md section 11)

## Shared-code proposals

_None: applied directly, for hh11909 to review._

## Observed issues (not fixed)

iOS still needs these steps, which need a Mac or an account and cannot be done in this PR:

1. Register `com.noteam.aqdy` as an iOS app in Firebase and add `GoogleService-Info.plist` to the Runner target.
2. Add its reversed client id as a URL scheme, for Google sign-in.
3. Turn on Push Notifications for the app id and upload an APNs key to Firebase.
4. Build and run on an iPhone. The iOS files here were edited without a Mac and never built.
