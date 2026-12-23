import 'dart:convert';
import 'dart:typed_data';

import 'package:aqdy/core/network/firebase_auth_interceptor.dart';
import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late _FakeIdTokenProvider provider;

  setUp(() {
    adapter = _FakeHttpClientAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = adapter;
  });

  tearDown(() {
    dio.close();
  });

  void installProvider(Future<String?> Function(bool forceRefresh) onGet) {
    provider = _FakeIdTokenProvider(onGet);
    dio.interceptors.add(
      FirebaseAuthInterceptor(dio: dio, tokenProvider: provider),
    );
  }

  test('adds the bearer token to requests', () async {
    installProvider((forceRefresh) async => 'token-1');

    await dio.get<Object?>('/v1/me');

    expect(adapter.requests.single.authorization, 'Bearer token-1');
    expect(provider.calls, [false]);
  });

  test('sends without an authorization header when signed out', () async {
    installProvider((forceRefresh) async => null);

    await dio.get<Object?>('/v1/me');

    expect(adapter.requests.single.authorization, isNull);
    expect(provider.calls, [false]);
  });

  test('refreshes once on 401 and preserves the original request', () async {
    var calls = 0;
    adapter.handler = (options) async {
      if (calls++ == 0) {
        return _jsonResponse({'error': 'unauthorized'}, 401);
      }
      return _jsonResponse({'ok': true});
    };
    installProvider(
      (forceRefresh) async => forceRefresh ? 'fresh-token' : 'stale-token',
    );

    final result = await dio.request<Object?>(
      '/v1/items',
      options: Options(method: 'POST'),
      queryParameters: {'page': 1},
      data: {'name': 'Example'},
    );

    expect(result.data, {'ok': true});
    expect(provider.calls, [false, true]);
    expect(adapter.requests, hasLength(2));
    for (final request in adapter.requests) {
      expect(request.method, 'POST');
      expect(request.path, '/v1/items');
      expect(request.queryParameters, {'page': 1});
      expect(request.data, {'name': 'Example'});
    }
    expect(adapter.requests.first.authorization, 'Bearer stale-token');
    expect(adapter.requests.last.authorization, 'Bearer fresh-token');
  });

  test(
    'retries FormData upload on 401 with fresh token and readable body',
    () async {
      var calls = 0;
      adapter.handler = (options) async {
        if (calls++ == 0) {
          return _jsonResponse({'error': 'unauthorized'}, 401);
        }
        return _jsonResponse({'ok': true});
      };
      installProvider(
        (forceRefresh) async => forceRefresh ? 'fresh-token' : 'stale-token',
      );

      final formData = FormData.fromMap({
        'description': 'contract',
        'file': MultipartFile.fromBytes(
          Uint8List.fromList([1, 2, 3]),
          filename: 'contract.pdf',
        ),
      });

      final result = await dio.request<Object?>(
        '/v1/upload',
        options: Options(method: 'POST'),
        data: formData,
      );

      expect(result.data, {'ok': true});
      expect(provider.calls, [false, true]);
      expect(adapter.requests, hasLength(2));
      for (final request in adapter.requests) {
        expect(request.method, 'POST');
        expect(request.path, '/v1/upload');
      }
      expect(adapter.requests.first.authorization, 'Bearer stale-token');
      expect(adapter.requests.last.authorization, 'Bearer fresh-token');

      // Both attempts carry a readable multipart body with the field and filename.
      expect(adapter.requestStreamContents, hasLength(2));
      for (final streamBytes in adapter.requestStreamContents) {
        final body = utf8.decode(streamBytes!);
        expect(body, contains('contract.pdf'));
        expect(body, contains('contract'));
      }
    },
  );

  test('does not retry a second 401', () async {
    adapter.handler = (options) async =>
        _jsonResponse({'error': 'unauthorized'}, 401);
    installProvider(
      (forceRefresh) async => forceRefresh ? 'fresh-token' : 'stale-token',
    );

    await expectLater(
      dio.get<Object?>('/v1/me'),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    expect(provider.calls, [false, true]);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.last.authorization, 'Bearer fresh-token');
  });

  test('does not refresh or retry non-401 errors', () async {
    adapter.handler = (options) async =>
        _jsonResponse({'error': 'failed'}, 500);
    installProvider((forceRefresh) async => 'token-1');

    await expectLater(
      dio.get<Object?>('/v1/me'),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'statusCode',
          500,
        ),
      ),
    );

    expect(provider.calls, [false]);
    expect(adapter.requests, hasLength(1));
  });

  test('forwards the 401 when refresh returns no token', () async {
    adapter.handler = (options) async =>
        _jsonResponse({'error': 'unauthorized'}, 401);
    installProvider(
      (forceRefresh) async => forceRefresh ? null : 'stale-token',
    );

    await expectLater(
      dio.get<Object?>('/v1/me'),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    expect(provider.calls, [false, true]);
    expect(adapter.requests, hasLength(1));
  });

  test('forwards the 401 when refresh fails', () async {
    adapter.handler = (options) async =>
        _jsonResponse({'error': 'unauthorized'}, 401);
    installProvider(
      (forceRefresh) async =>
          forceRefresh ? throw StateError('refresh failed') : 'stale-token',
    );

    await expectLater(
      dio.get<Object?>('/v1/me'),
      throwsA(
        isA<DioException>().having(
          (error) => error.response?.statusCode,
          'statusCode',
          401,
        ),
      ),
    );

    expect(provider.calls, [false, true]);
    expect(adapter.requests, hasLength(1));
  });
}

ResponseBody _jsonResponse(Object? data, [int statusCode = 200]) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

final class _FakeIdTokenProvider implements IdTokenProvider {
  _FakeIdTokenProvider(this._onGet);

  final Future<String?> Function(bool forceRefresh) _onGet;
  final List<bool> calls = [];

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async {
    calls.add(forceRefresh);
    return _onGet(forceRefresh);
  }
}

final class _CapturedRequest {
  const _CapturedRequest({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.data,
    required this.authorization,
  });

  final String method;
  final String path;
  final Map<String, dynamic> queryParameters;
  final Object? data;
  final String? authorization;
}

final class _FakeHttpClientAdapter implements HttpClientAdapter {
  Future<ResponseBody> Function(RequestOptions options) handler = (_) async =>
      _jsonResponse({'ok': true});
  final List<_CapturedRequest> requests = [];
  final List<Uint8List?> requestStreamContents = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestStreamContents.add(
      requestStream == null ? null : await _readStream(requestStream),
    );
    requests.add(
      _CapturedRequest(
        method: options.method,
        path: options.path,
        queryParameters: Map.of(options.queryParameters),
        data: options.data,
        authorization: options.headers['Authorization'] as String?,
      ),
    );
    return handler(options);
  }

  @override
  void close({bool force = false}) {}

  static Future<Uint8List> _readStream(Stream<Uint8List> stream) async {
    final bytes = <int>[];
    await for (final chunk in stream) {
      bytes.addAll(chunk);
    }
    return Uint8List.fromList(bytes);
  }
}
