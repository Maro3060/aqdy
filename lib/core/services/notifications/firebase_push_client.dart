import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Serializes a notification payload for a local-notification tap callback.
String encodePushPayload(Map<String, String> data) => jsonEncode(data);

/// Decodes a local-notification payload, returning an empty map when invalid.
Map<String, String> decodePushPayload(String? payload) {
  if (payload == null || payload.isEmpty) return const {};
  try {
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) return const {};
    final result = <String, String>{};
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (value is String) {
        result[entry.key] = value;
      } else if (value is num || value is bool) {
        result[entry.key] = '$value';
      } else {
        return const {};
      }
    }
    return result;
  } catch (_) {
    return const {};
  }
}

/// The payload of a local notification whose tap launched the app, or null.
Map<String, String>? launchTapData(NotificationAppLaunchDetails? details) {
  if (details == null || !details.didNotificationLaunchApp) return null;
  final data = decodePushPayload(details.notificationResponse?.payload);
  return data.isEmpty ? null : data;
}

/// Production adapter around Firebase Auth, FCM and local notifications.
final class FirebasePushClient implements PushClient {
  factory FirebasePushClient({
    required FirebaseAuth auth,
    required FirebaseMessaging messaging,
    required FlutterLocalNotificationsPlugin notifications,
  }) => FirebasePushClient._(auth, messaging, notifications);

  FirebasePushClient._(this._auth, this._messaging, this._notifications);

  static const _channelId = 'aqdy_notifications';

  // Android validates this as an app drawable resource. The system info icon
  // is an interim default until a dedicated native notification icon exists.
  static const _androidDefaultIcon = 'android:drawable/ic_dialog_info';

  final FirebaseAuth _auth;
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _notifications;
  late final StreamController<Map<String, String>> _tapController =
      StreamController.broadcast(onListen: _flushInitialTap);

  /// A push tap that launched the app from a terminated state. Held until the
  /// app subscribes to [notificationTaps], after the router is ready.
  Map<String, String>? _initialTap;

  bool _initialized = false;
  int _nextNotificationId = 1;

  @override
  Stream<bool> get authStates =>
      _auth.authStateChanges().map((user) => user != null);

  @override
  Stream<String> get tokenRefreshes {
    // ignore: deprecated_member_use
    return _messaging.onTokenRefresh;
  }

  @override
  Stream<PushMessageData> get foregroundMessages =>
      FirebaseMessaging.onMessage.expand((message) {
        final mapped = _toPushMessage(message);
        return mapped == null ? const [] : [mapped];
      });

  @override
  Stream<Map<String, String>> get notificationTaps => _tapController.stream;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_androidDefaultIcon),
        // Permission is requested separately via [requestPermission] after the
        // first frame, not during initialization.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final data = decodePushPayload(response.payload);
        if (data.isNotEmpty) {
          _tapController.add(data);
        }
      },
    );

    // A push tapped while the app was in the background is shown by Android/
    // FCM itself, so its tap arrives here, not through the callback above.
    FirebaseMessaging.onMessageOpenedApp.listen(_emitTap);

    // A push that launched the app from a terminated state is delivered once,
    // before anything listens; hold it until the app subscribes after startup.
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _initialTap = _tapData(initialMessage);
    }
    // Same for a local notification (a reminder, or a push shown while the app
    // was open): its tap does not reach the callback above on a cold start.
    _initialTap ??= launchTapData(
      await _notifications.getNotificationAppLaunchDetails(),
    );

    _initialized = true;
  }

  @override
  Future<void> requestPermission() async {
    if (Platform.isIOS) {
      await _messaging.requestPermission();
    } else if (Platform.isAndroid) {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
    }
    // Other platforms: notification permission is not applicable.
  }

  @override
  Future<String?> currentToken() async {
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  @override
  Future<void> showForeground(PushMessageData message) async {
    final id = _nextNotificationId++;
    await _notifications.show(
      id: id,
      title: message.title,
      body: message.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Aqdy',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: encodePushPayload(message.data),
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();

  PushMessageData? _toPushMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return null;
    return PushMessageData(
      title: notification.title,
      body: notification.body,
      data: _tapData(message) ?? const {},
    );
  }

  /// Emits a held initial tap to the first subscriber, then forgets it.
  void _flushInitialTap() {
    final tap = _initialTap;
    if (tap == null) return;
    _initialTap = null;
    _tapController.add(tap);
  }

  void _emitTap(RemoteMessage message) {
    final data = _tapData(message);
    if (data != null) {
      _tapController.add(data);
    }
  }

  /// Stringifies [RemoteMessage.data] for the tap stream; null when empty.
  Map<String, String>? _tapData(RemoteMessage message) {
    if (message.data.isEmpty) return null;
    return {
      for (final entry in message.data.entries) entry.key: '${entry.value}',
    };
  }
}
