import 'dart:async';
import 'dart:typed_data';

import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/features/settings/data/datasources/firebase_account_auth.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> events;
  late _FakePushClient client;
  late _FakeHttpClientAdapter adapter;
  late Dio dio;
  late PushService pushService;

  setUp(() async {
    events = [];
    client = _FakePushClient(events: events);
    adapter = _FakeHttpClientAdapter()..onRequest = () => events.add('delete');
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
    pushService = PushService(
      client: client,
      apiClient: () => ApiClient(dio, const DioExceptionMapper()),
      hasBackend: true,
      platform: 'android',
    );
    await pushService.start();
    client.authController.add(true);
    await pumpEventQueue();
    adapter.requests.clear();
    events.clear();
  });

  tearDown(() async {
    await pushService.dispose();
    dio.close();
    await client.close();
  });

  test(
    'signs out through PushService, deleting the device token first',
    () async {
      final auth = FirebaseAccountAuth(_FakeFirebaseAuth(), pushService);

      await auth.signOut();

      expect(events, ['token', 'delete', 'signout']);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.path, '/v1/devices/fcm-token');
    },
  );

  test('does not call Firebase sign-out directly', () async {
    final firebaseAuth = _FakeFirebaseAuth();
    final auth = FirebaseAccountAuth(firebaseAuth, pushService);

    await auth.signOut();

    expect(firebaseAuth.signOutCalls, 0);
  });
}

final class _FakeFirebaseAuth extends Fake implements FirebaseAuth {
  int signOutCalls = 0;

  @override
  Future<void> signOut() async {
    signOutCalls++;
    throw StateError('FirebaseAuth.signOut must not be called directly');
  }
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

  int signOutCalls = 0;

  @override
  Stream<bool> get authStates => authController.stream;

  @override
  Stream<String> get tokenRefreshes => tokenController.stream;

  @override
  Stream<PushMessageData> get foregroundMessages => messageController.stream;

  @override
  Stream<Map<String, String>> get notificationTaps => tapController.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestPermission() async {}

  @override
  Future<String?> currentToken() async {
    events.add('token');
    return 'fcm-token';
  }

  @override
  Future<void> showForeground(PushMessageData message) async {}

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
    return Future.value(ResponseBody.fromString('', 204));
  }

  @override
  void close({bool force = false}) {}
}
