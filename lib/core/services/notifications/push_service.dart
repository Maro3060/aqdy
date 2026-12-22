import 'dart:async';

import 'package:aqdy/core/network/api_client.dart';

/// A visible push payload and its data map, with no logging of sensitive text.
final class PushMessageData {
  const PushMessageData({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, String> data;
}

/// Platform boundary around Firebase Messaging and local notifications.
abstract interface class PushClient {
  Stream<bool> get authStates;
  Stream<String> get tokenRefreshes;
  Stream<PushMessageData> get foregroundMessages;
  Stream<Map<String, String>> get notificationTaps;

  Future<void> initialize();
  Future<void> requestPermission();
  Future<String?> currentToken();
  Future<void> showForeground(PushMessageData message);
  Future<void> signOut();
}

/// Owns device-token registration, foreground display and sign-out ordering.
final class PushService {
  factory PushService({
    required PushClient client,
    required ApiClient Function() apiClient,
    required bool hasBackend,
    required String platform,
  }) => PushService._(client, apiClient, hasBackend, platform);

  PushService._(
    this._client,
    this._apiClient,
    this._hasBackend,
    this._platform,
  );

  final PushClient _client;
  final ApiClient Function() _apiClient;
  final bool _hasBackend;
  final String _platform;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _started = false;
  bool _disposed = false;
  bool _signedIn = false;

  Stream<Map<String, String>> get notificationTaps => _client.notificationTaps;

  bool get _platformSupported => _platform == 'android' || _platform == 'ios';

  /// Requests notification permission from the OS. Swallows failures so a
  /// denial or unavailable platform never crashes the app. Called after the
  /// first frame (see bootstrap), never before.
  Future<void> requestPermission() async {
    try {
      await _client.requestPermission();
    } catch (_) {}
  }

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;

    try {
      await _client.initialize();
    } catch (_) {
      return;
    }
    if (_disposed) return;

    _subscriptions.add(
      _client.authStates.distinct().listen((signedIn) {
        _signedIn = signedIn;
        if (signedIn) {
          unawaited(_registerCurrentToken());
        }
      }, onError: (Object _, StackTrace _) {}),
    );
    _subscriptions.add(
      _client.tokenRefreshes.listen((token) {
        if (_signedIn) {
          unawaited(_register(token));
        }
      }, onError: (Object _, StackTrace _) {}),
    );
    _subscriptions.add(
      _client.foregroundMessages.listen((message) {
        if (_isVisible(message)) {
          unawaited(_show(message));
        }
      }, onError: (Object _, StackTrace _) {}),
    );
  }

  Future<void> signOut() async {
    String? token;
    try {
      token = await _client.currentToken();
    } catch (_) {
      token = null;
    }

    if (_signedIn && _hasBackend && token != null && token.isNotEmpty) {
      try {
        await _apiClient().delete('/v1/devices/${Uri.encodeComponent(token)}');
      } catch (_) {}
    }

    try {
      await _client.signOut();
    } finally {
      _signedIn = false;
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in List.of(_subscriptions)) {
      await subscription.cancel();
    }
    _subscriptions.clear();
  }

  Future<void> _registerCurrentToken() async {
    String? token;
    try {
      token = await _client.currentToken();
    } catch (_) {
      return;
    }
    if (!_signedIn) return;
    await _register(token);
  }

  Future<void> _register(String? token) async {
    if (!_hasBackend ||
        !_signedIn ||
        token == null ||
        token.isEmpty ||
        !_platformSupported) {
      return;
    }
    try {
      await _apiClient().post(
        '/v1/devices',
        data: {'token': token, 'platform': _platform},
      );
    } catch (_) {}
  }

  bool _isVisible(PushMessageData message) {
    final title = message.title?.trim() ?? '';
    final body = message.body?.trim() ?? '';
    return title.isNotEmpty || body.isNotEmpty;
  }

  Future<void> _show(PushMessageData message) async {
    try {
      await _client.showForeground(message);
    } catch (_) {}
  }
}
