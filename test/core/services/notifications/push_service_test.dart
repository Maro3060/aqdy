import 'dart:async';
import 'dart:typed_data';

import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late _FakePushClient client;
  late _FakeHttpClientAdapter adapter;
  late Dio dio;
  late PushService service;
  late List<String> events;

  setUp(() {
    events = [];
    client = _FakePushClient(events: events);
    adapter = _FakeHttpClientAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    service = _createService(client: client, dio: dio);
  });

  tearDown(() async {
    await service.dispose();
    dio.close();
    await client.close();
  });

  test('posts the current token after signed-in startup', () async {
    await service.start();

    client.authController.add(true);
    await pumpEventQueue();

    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.method, 'POST');
    expect(adapter.requests.single.path, '/v1/devices');
    expect(adapter.requests.single.data, {
      'token': 'fcm-token',
      'platform': 'android',
    });
  });

  test('posts refreshed tokens only while signed in', () async {
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();
    adapter.requests.clear();

    client.tokenController.add('refreshed-token');
    await pumpEventQueue();

    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.data, {
      'token': 'refreshed-token',
      'platform': 'android',
    });

    client.authController.add(false);
    await pumpEventQueue();
    adapter.requests.clear();

    client.tokenController.add('ignored-token');
    await pumpEventQueue();

    expect(adapter.requests, isEmpty);
  });

  test('ignores null and empty tokens', () async {
    client.currentTokenValue = null;
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();

    client.tokenController.add('');
    await pumpEventQueue();

    expect(adapter.requests, isEmpty);
  });

  test('ignores unsupported platforms', () async {
    await service.dispose();
    service = _createService(client: client, dio: dio, platform: 'windows');

    await service.start();
    client.authController.add(true);
    client.tokenController.add('fcm-token');
    await pumpEventQueue();

    expect(adapter.requests, isEmpty);
  });

  test('does not resolve ApiClient without a backend', () async {
    var apiClientCalls = 0;
    await service.dispose();
    service = _createService(
      client: client,
      dio: dio,
      hasBackend: false,
      apiClient: () {
        apiClientCalls++;
        throw StateError('ApiClient must stay lazy');
      },
    );

    await service.start();
    client.authController.add(true);
    client.tokenController.add('fcm-token');
    await pumpEventQueue();

    expect(apiClientCalls, 0);
    expect(adapter.requests, isEmpty);
  });

  test('starting twice does not duplicate listeners', () async {
    await service.start();
    await service.start();

    expect(client.initializeCalls, 1);
    expect(client.requestPermissionCalls, 0);

    client.authController.add(true);
    await pumpEventQueue();
    client.tokenController.add('refreshed-token');
    await pumpEventQueue();

    expect(adapter.requests, hasLength(2));
  });

  test('start does not request permission', () async {
    await service.start();

    expect(client.initializeCalls, 1);
    expect(client.requestPermissionCalls, 0);
  });

  test('requestPermission delegates to client once', () async {
    await service.requestPermission();

    expect(client.requestPermissionCalls, 1);
  });

  test('requestPermission swallows client failure', () async {
    client.requestPermissionError = StateError('permission failed');

    await service.requestPermission();

    expect(client.requestPermissionCalls, 1);
  });

  test('swallows plugin, token and request failures', () async {
    client.tokenError = StateError('token failed');
    client.showError = StateError('show failed');
    adapter.handler = (options) => throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );

    await service.start();
    client.authController.add(true);
    client.tokenController.add('refreshed-token');
    client.authController.addError(StateError('auth stream failed'));
    client.tokenController.addError(StateError('token stream failed'));
    client.messageController.addError(StateError('message stream failed'));
    client.messageController.add(
      const PushMessageData(title: 'Title', body: 'Body'),
    );
    await pumpEventQueue();

    expect(client.shownMessages, hasLength(1));
  });

  test('survives local notification initialization failure', () async {
    client.initializeError = StateError('plugin failed');

    await service.start();
    client.authController.add(true);
    await pumpEventQueue();

    expect(adapter.requests, isEmpty);
  });

  test('deletes the encoded token before signing out', () async {
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();
    adapter.requests.clear();
    adapter.onRequest = () => events.add('delete');
    events.clear();

    await service.signOut();

    expect(events, ['token', 'delete', 'signout']);
    expect(adapter.requests, hasLength(1));
    expect(adapter.requests.single.method, 'DELETE');
    expect(adapter.requests.single.path, '/v1/devices/fcm-token');
    expect(adapter.requests.single.data, isNull);
  });

  test('deletes an encoded token path safely', () async {
    client.currentTokenValue = 'token/with space';
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();
    adapter.requests.clear();

    await service.signOut();

    expect(adapter.requests.single.path, '/v1/devices/token%2Fwith%20space');
  });

  test('signs out when token lookup or deletion fails', () async {
    client.tokenError = StateError('token failed');
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();

    await service.signOut();

    expect(client.signOutCalls, 1);

    client.tokenError = null;
    await service.dispose();
    service = _createService(client: client, dio: dio);
    adapter.handler = (options) => throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
    await service.start();
    client.authController.add(true);
    await pumpEventQueue();

    await service.signOut();

    expect(client.signOutCalls, 2);
  });

  test('does not delete a token while signed out', () async {
    await service.start();
    client.authController.add(false);
    await pumpEventQueue();

    await service.signOut();

    expect(adapter.requests, isEmpty);
    expect(client.signOutCalls, 1);
  });

  test('shows visible messages once and skips data-only messages', () async {
    await service.start();

    const message = PushMessageData(
      title: 'عقد',
      body: 'تم تحليل العقد',
      data: {'chat_id': 'chat-1', 'type': 'analysis_done'},
    );
    client.messageController.add(message);
    await pumpEventQueue();

    expect(client.shownMessages, hasLength(1));
    expect(client.shownMessages.single.title, 'عقد');
    expect(client.shownMessages.single.body, 'تم تحليل العقد');
    expect(client.shownMessages.single.data, message.data);

    client.messageController.add(
      const PushMessageData(data: {'chat_id': 'chat-2'}),
    );
    await pumpEventQueue();

    expect(client.shownMessages, hasLength(1));
  });

  test('passes notification taps through without navigating', () async {
    await service.start();
    final taps = <Map<String, String>>[];
    final subscription = service.notificationTaps.listen(taps.add);
    addTearDown(subscription.cancel);

    client.tapController.add({
      'type': 'analysis_done',
      'chat_id': 'chat-1',
      'notification_id': 'notification-1',
    });
    await pumpEventQueue();

    expect(taps, [
      {
        'type': 'analysis_done',
        'chat_id': 'chat-1',
        'notification_id': 'notification-1',
      },
    ]);
  });

  test('dispose stops listener work and is idempotent', () async {
    await service.start();
    await service.dispose();

    client.authController.add(true);
    client.messageController.add(
      const PushMessageData(title: 'Title', body: 'Body'),
    );
    await pumpEventQueue();

    expect(adapter.requests, isEmpty);
    expect(client.shownMessages, isEmpty);

    await service.dispose();
  });
}

PushService _createService({
  required _FakePushClient client,
  required Dio dio,
  bool hasBackend = true,
  String platform = 'android',
  ApiClient Function()? apiClient,
}) {
  return PushService(
    client: client,
    apiClient: apiClient ?? () => ApiClient(dio, const DioExceptionMapper()),
    hasBackend: hasBackend,
    platform: platform,
  );
}

final class _FakePushClient implements PushClient {
  _FakePushClient({required this.events});

  final List<String> events;
  final authController = StreamController<bool>.broadcast(sync: true);
  final tokenController = StreamController<String>.broadcast(sync: true);
  final messageController = StreamController<PushMessageData>.broadcast(
    sync: true,
  );
  final tapController = StreamController<Map<String, String>>.broadcast(
    sync: true,
  );

  String? currentTokenValue = 'fcm-token';
  Object? tokenError;
  Object? showError;
  Object? initializeError;
  Object? requestPermissionError;
  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  int signOutCalls = 0;
  final List<PushMessageData> shownMessages = [];

  @override
  Stream<bool> get authStates => authController.stream;

  @override
  Stream<String> get tokenRefreshes => tokenController.stream;

  @override
  Stream<PushMessageData> get foregroundMessages => messageController.stream;

  @override
  Stream<Map<String, String>> get notificationTaps => tapController.stream;

  @override
  Future<void> initialize() async {
    initializeCalls++;
    final error = initializeError;
    if (error != null) throw error;
  }

  @override
  Future<void> requestPermission() async {
    requestPermissionCalls++;
    final error = requestPermissionError;
    if (error != null) throw error;
  }

  @override
  Future<String?> currentToken() async {
    events.add('token');
    final error = tokenError;
    if (error != null) throw error;
    return currentTokenValue;
  }

  @override
  Future<void> showForeground(PushMessageData message) async {
    shownMessages.add(message);
    final error = showError;
    if (error != null) throw error;
  }

  @override
  Future<void> signOut() async {
    events.add('signout');
    signOutCalls++;
  }

  Future<void> close() async {
    await authController.close();
    await tokenController.close();
    await messageController.close();
    await tapController.close();
  }
}

final class _CapturedRequest {
  const _CapturedRequest({
    required this.method,
    required this.path,
    required this.data,
  });

  final String method;
  final String path;
  final Object? data;
}

final class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<_CapturedRequest> requests = [];
  Future<ResponseBody> Function(RequestOptions options)? handler;
  void Function()? onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    onRequest?.call();
    requests.add(
      _CapturedRequest(
        method: options.method,
        path: options.path,
        data: options.data,
      ),
    );
    final currentHandler = handler;
    if (currentHandler != null) return currentHandler(options);
    return Future.value(ResponseBody.fromString('', 204));
  }

  @override
  void close({bool force = false}) {}
}
