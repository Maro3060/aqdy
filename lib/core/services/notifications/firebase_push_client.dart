import 'dart:async';
import 'dart:convert';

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
  final StreamController<Map<String, String>> _tapController =
      StreamController.broadcast();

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
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        final data = decodePushPayload(response.payload);
        if (data.isNotEmpty) {
          _tapController.add(data);
        }
      },
    );

    // FCM taps when the app is backgrounded or killed: route them through the
    // same notificationTaps stream as local-notification taps so the feature
    // layer can open the linked chat without importing core code.
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      if (message.data.isNotEmpty) {
        _tapController.add(Map<String, String>.from(message.data));
      }
    });

    final initial = await _messaging.getInitialMessage();
    if (initial != null && initial.data.isNotEmpty) {
      _tapController.add(Map<String, String>.from(initial.data));
    }

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    _initialized = true;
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
      data: {
        for (final entry in message.data.entries) entry.key: '${entry.value}',
      },
    );
  }
}
