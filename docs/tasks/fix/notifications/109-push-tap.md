# Task: Open the chat from a background/terminated push tap (#109)

- **Branch:** `fix/notifications/109-push-tap`
- **Feature:** `notifications`
- **Dev:** nesmaelsayed393
- **Goal:** Tapping a reminder/analysis push while the app is in the background, or a tap that launches
  the app from a terminated state, opens the chat linked to the push's `chat_id` instead of the last
  screen.

## Scope declaration

- `lib/core/services/notifications/firebase_push_client.dart` — **protected** (`hh11909`): feed
  `FirebaseMessaging.onMessageOpenedApp` and `getInitialMessage()` into `notificationTaps`.
- `lib/app.dart` — **protected** (`hh11909`): subscribe to the tap stream after the first frame and
  open `AppRoutes.chatFor(chat_id)`.
- `lib/main.dart` — **protected** (`hh11909`): pass `getIt<PushService>().notificationTaps` to `App`.
- `test/features/notifications/push_tap_wiring_test.dart` — new wiring tests.
- `docs/tasks/fix/notifications/109-push-tap.md` — this file.

Out of scope: other features, packages, backend.

## Design

- `FirebasePushClient` already emitted taps from local notifications (`onDidReceiveNotificationResponse`),
  which only exist while the app is open. Add the two FCM paths:
  - `onMessageOpenedApp`: app was in the background; emit the message's `data`.
  - `getInitialMessage()`: app was terminated; it returns once at startup. Hold it in `_initialTap`
    and flush it to the first `notificationTaps` subscriber, so the router is mounted first.
- `App` subscribes in a post-frame callback (router ready) and navigates when `chat_id` is present.
  The tap stream is injected (`pushTaps`) so `App` stays testable and does not import Firebase.
- There was **no existing consumer** of `notificationTaps` anywhere in `lib/`, so local-notification taps
  were also not navigating. This adds the single consumer in the composition root.

## Tests to write first

- [x] A push tap with `chat_id` moves from `/notifications` to the chat page.
- [x] A push tap without `chat_id` leaves the current screen alone.

## Steps / TODO

- [x] 1. Add `onMessageOpenedApp` + buffered `getInitialMessage()` to the push client.
- [x] 2. Inject `pushTaps` into `App` and navigate from `chat_id` after the first frame.
- [x] 3. Pass the stream from `main.dart`.
- [x] 4. Add wiring tests.
- [x] 5. `flutter analyze --no-pub` + `flutter test`.
- [ ] Final: `hh11909` reviews/merges; then verify on a phone (background and swiped-away taps).

## Shared-code proposals

These are applied on this branch for `hh11909` to review and merge (shared-change PR).

### Proposal: FCM background/initial taps feed `notificationTaps`

- File: `lib/core/services/notifications/firebase_push_client.dart`
- Why: background and cold-start taps never reach the local-notification callback.

```diff
-  final StreamController<Map<String, String>> _tapController =
-      StreamController.broadcast();
+  late final StreamController<Map<String, String>> _tapController =
+      StreamController.broadcast(onListen: _flushInitialTap);
+
+  Map<String, String>? _initialTap;
@@ initialize()
+    FirebaseMessaging.onMessageOpenedApp.listen(_emitTap);
+    final initialMessage = await _messaging.getInitialMessage();
+    if (initialMessage != null) {
+      _initialTap = _tapData(initialMessage);
+    }
@@ helpers
+  void _flushInitialTap() {
+    final tap = _initialTap;
+    if (tap == null) return;
+    _initialTap = null;
+    _tapController.add(tap);
+  }
+
+  void _emitTap(RemoteMessage message) {
+    final data = _tapData(message);
+    if (data != null) _tapController.add(data);
+  }
+
+  Map<String, String>? _tapData(RemoteMessage message) {
+    if (message.data.isEmpty) return null;
+    return {
+      for (final entry in message.data.entries) entry.key: '${entry.value}',
+    };
+  }
```

### Proposal: composition root consumes push taps

- Files: `lib/app.dart`, `lib/main.dart`
- Why: nothing subscribed to `notificationTaps`, so no tap opened a chat.

```diff
 // lib/main.dart
+import 'package:aqdy/core/services/notifications/push_service.dart';
     subscriptionCubit: getIt<SubscriptionCubit>(),
+    pushTaps: getIt<PushService>().notificationTaps,

 // lib/app.dart
+  final Stream<Map<String, String>>? pushTaps;
+  StreamSubscription<Map<String, String>>? _pushTapSubscription;
+
+  void _listenForPushTaps() {
+    final taps = widget.pushTaps;
+    if (taps == null) return;
+    WidgetsBinding.instance.addPostFrameCallback((_) {
+      if (!mounted) return;
+      _pushTapSubscription = taps.listen(_onPushTap);
+    });
+  }
+
+  void _onPushTap(Map<String, String> data) {
+    final chatId = data['chat_id'];
+    if (chatId == null || chatId.isEmpty) return;
+    _appRouter.router.go(AppRoutes.chatFor(chatId));
+  }
```

## Observed issues (not fixed)

- `notificationTaps` had no consumer before this branch (local taps did not navigate either).
- The `google_sign_in` analyzer errors after pulling `develop` were a stale local `.dart_tool`;
  `flutter pub get` fixed them (`pubspec.lock` unchanged).

## Progress log

- 2026-12-21: Added FCM background/cold-start taps, injected `pushTaps` into `App`, navigated from
  `chat_id`, added two wiring tests. `flutter analyze --no-pub` clean; full suite 812 passed.
