import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/network/sse_event.dart';
import 'package:aqdy/core/network/sse_reader.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Dio dio;
  late _FakeHttpClientAdapter adapter;
  late SseReader reader;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    adapter = _FakeHttpClientAdapter();
    dio.httpClientAdapter = adapter;
    reader = SseReader(
      dio,
      const DioExceptionMapper(),
      reconnectDelay: Duration.zero,
    );
  });

  tearDown(() {
    dio.close();
  });

  test('streams ordered typed events with the expected request', () async {
    adapter.reply('''
event: risk
data: {"risk_level":"safe"}

event: explanation
data: {"md":"hello"}

event: done
data: {"analysis_id":"analysis-1","message_id":"message-1"}

''');

    final events = await reader
        .read('/v1/jobs/job-1/events', queryParameters: {'cursor': 'next'})
        .toList();

    expect(events.map((event) => event.name), ['risk', 'explanation', 'done']);
    expect(events[0].data, {'risk_level': 'safe'});
    expect(events[1].data, {'md': 'hello'});
    expect(events[2].data, {
      'analysis_id': 'analysis-1',
      'message_id': 'message-1',
    });

    expect(adapter.requests, hasLength(1));
    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.path, '/v1/jobs/job-1/events');
    expect(request.queryParameters, {'cursor': 'next'});
    expect(request.responseType, ResponseType.stream);
    expect(_header(request, 'accept'), 'text/event-stream');
    expect(_header(request, 'cache-control'), 'no-cache');
  });

  test('parses fragmented UTF-8, CRLF, comments, and multiline data', () async {
    const body =
        ': heartbeat\r\n'
        'event: clause\r\n'
        'data: {"title":"عقد"}\r\n'
        '\r\n'
        'event: explanation\r\n'
        'data: {"md":\r\n'
        'data: "line one\\nline two"}\r\n'
        '\r\n'
        'event: done\n'
        'data: {"message_id":"message-1"}\n\n';
    final bytes = utf8.encode(body);
    adapter.replyBytes([
      for (final byte in bytes) [byte],
    ]);

    final events = await reader.read('/events').toList();

    expect(events.map((event) => event.name), [
      'clause',
      'explanation',
      'done',
    ]);
    expect(events[0].data, {'title': 'عقد'});
    expect(events[1].data, {'md': 'line one\nline two'});
  });

  for (final payload in ['{"secret": nope}', '["secret"]']) {
    test(
      'rejects malformed or non-object JSON without reconnecting: $payload',
      () async {
        adapter.reply('event: clause\ndata: $payload\n\n');

        await expectLater(
          reader.read('/events').toList(),
          throwsA(
            isA<ServerException>().having(
              (error) => error.message,
              'message',
              isNot(contains('secret')),
            ),
          ),
        );
        expect(adapter.requests, hasLength(1));
      },
    );
  }

  test('reconnects after premature EOF and continues through done', () async {
    adapter.reply('event: risk\ndata: {"risk_level":"caution"}\n\n');
    adapter.reply('event: done\ndata: {"analysis_id":"analysis-1"}\n\n');

    final events = await reader
        .read('/events', queryParameters: {'job': 'job-1'})
        .toList();

    expect(events.map((event) => event.name), ['risk', 'done']);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests[0].path, '/events');
    expect(adapter.requests[1].path, '/events');
    expect(adapter.requests[0].queryParameters, {'job': 'job-1'});
    expect(adapter.requests[1].queryParameters, {'job': 'job-1'});
  });

  test('calls onReconnect before each replayed connection', () async {
    adapter.reply('event: risk\ndata: {"risk_level":"caution"}\n\n');
    adapter.reply('event: done\ndata: {"analysis_id":"analysis-1"}\n\n');
    var reconnects = 0;

    final events = await reader
        .read('/events', onReconnect: () => reconnects++)
        .toList();

    expect(events.map((event) => event.name), ['risk', 'done']);
    expect(reconnects, 1);
    expect(adapter.requests, hasLength(2));
  });

  test('does not call onReconnect for a normal stream', () async {
    adapter.reply('event: done\ndata: {"message_id":"message-1"}\n\n');
    var reconnects = 0;

    await reader.read('/events', onReconnect: () => reconnects++).toList();

    expect(reconnects, 0);
    expect(adapter.requests, hasLength(1));
  });

  test('reconnects after a retryable transport failure', () async {
    adapter.fail();
    adapter.reply('event: done\ndata: {"message_id":"message-1"}\n\n');

    final events = await reader.read('/events').toList();

    expect(events.single.name, 'done');
    expect(adapter.requests, hasLength(2));
  });

  test(
    'stops with NetworkException after reconnect attempts are exhausted',
    () async {
      reader = SseReader(
        dio,
        const DioExceptionMapper(),
        maxReconnects: 2,
        reconnectDelay: Duration.zero,
      );
      adapter.fail();
      adapter.fail();
      adapter.fail();

      await expectLater(
        reader.read('/events').toList(),
        throwsA(isA<NetworkException>()),
      );
      expect(adapter.requests, hasLength(3));
    },
  );

  test('emits an error event and closes without reconnecting', () async {
    adapter.reply(
      'event: error\ndata: {"code":"internal","message":"failed"}\n\n',
    );
    adapter.reply('event: done\ndata: {"message_id":"unexpected"}\n\n');

    final events = await reader.read('/events').toList();

    expect(events.single.name, 'error');
    expect(events.single.data, {'code': 'internal', 'message': 'failed'});
    expect(adapter.requests, hasLength(1));
  });

  test('maps a bad HTTP response without reconnecting', () async {
    adapter.handlers.add(
      (_) => ResponseBody.fromString(
        'server error',
        500,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );

    await expectLater(
      reader.read('/events').toList(),
      throwsA(
        isA<ServerException>().having(
          (error) => error.statusCode,
          'statusCode',
          500,
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('cancelling the subscription prevents further reconnects', () async {
    final bodyReady = Completer<StreamController<Uint8List>>();
    adapter.handlers.add((_) {
      final bodyController = StreamController<Uint8List>();
      bodyReady.complete(bodyController);
      return ResponseBody(bodyController.stream, 200, headers: _sseHeaders);
    });

    final events = <SseEvent>[];
    final firstEvent = Completer<void>();
    final subscription = reader.read('/events').listen((event) {
      events.add(event);
      if (!firstEvent.isCompleted) {
        firstEvent.complete();
      }
    });

    final bodyController = await bodyReady.future.timeout(
      const Duration(seconds: 2),
    );
    bodyController.add(
      Uint8List.fromList(
        utf8.encode('event: risk\ndata: {"risk_level":"safe"}\n\n'),
      ),
    );
    await firstEvent.future.timeout(const Duration(seconds: 2));
    await subscription.cancel();
    await bodyController.close();
    await Future<void>.delayed(Duration.zero);

    expect(events.single.name, 'risk');
    expect(adapter.requests, hasLength(1));
  });
}

String? _header(RequestOptions options, String name) {
  for (final entry in options.headers.entries) {
    if (entry.key.toLowerCase() == name) {
      return entry.value?.toString();
    }
  }
  return null;
}

const _sseHeaders = {
  Headers.contentTypeHeader: ['text/event-stream'],
};

final class _FakeHttpClientAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  final List<FutureOr<ResponseBody> Function(RequestOptions)> handlers = [];

  void reply(String body) {
    replyBytes([utf8.encode(body)]);
  }

  void replyBytes(List<List<int>> chunks) {
    handlers.add((_) => _streamResponse(chunks));
  }

  void fail() {
    handlers.add(
      (options) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final index = requests.length - 1;
    if (index >= handlers.length) {
      throw StateError('Unexpected request ${requests.length}');
    }
    return handlers[index](options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _streamResponse(List<List<int>> chunks, {int statusCode = 200}) {
  return ResponseBody(
    Stream<Uint8List>.fromIterable(chunks.map(Uint8List.fromList)),
    statusCode,
    headers: _sseHeaders,
  );
}
