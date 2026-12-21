import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/network/sse_event.dart';
import 'package:dio/dio.dart';

/// Reads server-sent events from a Dio endpoint.
///
/// A stream closes normally after a terminal `done` or `error` event.
/// Interrupted streams reconnect a limited number of times before failing.
final class SseReader {
  SseReader(
    this._dio,
    this._mapper, {
    this.maxReconnects = 3,
    this.reconnectDelay = const Duration(seconds: 1),
  }) : assert(maxReconnects >= 0),
       assert(!reconnectDelay.isNegative);

  final Dio _dio;
  final DioExceptionMapper _mapper;
  final int maxReconnects;
  final Duration reconnectDelay;

  Stream<SseEvent> read(
    String path, {
    Map<String, dynamic>? queryParameters,
    void Function()? onReconnect,
  }) {
    late StreamController<SseEvent> controller;
    CancelToken? activeRequest;
    Timer? retryTimer;
    var closed = false;
    var cancelled = false;
    var reconnectCount = 0;

    void closeWithError(Object error, StackTrace stackTrace) {
      if (closed) {
        return;
      }
      closed = true;
      activeRequest?.cancel();
      retryTimer?.cancel();
      controller.addError(error, stackTrace);
      unawaited(controller.close());
    }

    void closeNormally() {
      if (closed) {
        return;
      }
      closed = true;
      activeRequest?.cancel();
      retryTimer?.cancel();
      unawaited(controller.close());
    }

    Future<void> connect() async {
      if (closed || cancelled) {
        return;
      }

      final cancelToken = CancelToken();
      activeRequest = cancelToken;
      try {
        final response = await _dio.get<ResponseBody>(
          path,
          queryParameters: queryParameters,
          cancelToken: cancelToken,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: Duration.zero,
            headers: const {
              'Accept': 'text/event-stream',
              'Cache-Control': 'no-cache',
            },
          ),
        );
        if (closed || cancelled) {
          cancelToken.cancel();
          return;
        }

        final body = response.data;
        if (body == null) {
          closeWithError(
            const ServerException('The server returned an empty event stream.'),
            StackTrace.current,
          );
          return;
        }

        // A reconnected request replays the job's events from the start.
        if (reconnectCount > 0) {
          onReconnect?.call();
        }

        await for (final event in _parse(body.stream)) {
          if (closed || cancelled) {
            return;
          }
          controller.add(event);
          if (event.name == 'done' || event.name == 'error') {
            closeNormally();
            return;
          }
        }
      } on DioException catch (error, stackTrace) {
        if (closed || cancelled || CancelToken.isCancel(error)) {
          return;
        }
        if (error.type == DioExceptionType.badResponse) {
          closeWithError(_mapper.map(error), stackTrace);
          return;
        }
      } on FormatException catch (error, stackTrace) {
        if (closed || cancelled) {
          return;
        }
        closeWithError(
          const ServerException('The server returned an invalid event stream.'),
          stackTrace,
        );
        return;
      } on ServerException catch (error, stackTrace) {
        if (closed || cancelled) {
          return;
        }
        closeWithError(error, stackTrace);
        return;
      } catch (error, stackTrace) {
        if (closed || cancelled) {
          return;
        }
        closeWithError(
          const NetworkException('A network error occurred.'),
          stackTrace,
        );
        return;
      } finally {
        if (identical(activeRequest, cancelToken)) {
          activeRequest = null;
        }
        if (!cancelToken.isCancelled) {
          cancelToken.cancel();
        }
      }

      if (closed || cancelled) {
        return;
      }
      if (reconnectCount >= maxReconnects) {
        closeWithError(
          const NetworkException('A network error occurred.'),
          StackTrace.current,
        );
        return;
      }
      reconnectCount++;
      if (reconnectDelay == Duration.zero) {
        scheduleMicrotask(connect);
      } else {
        retryTimer = Timer(reconnectDelay, connect);
      }
    }

    controller = StreamController<SseEvent>(
      onListen: () => unawaited(connect()),
      onCancel: () {
        cancelled = true;
        activeRequest?.cancel();
        retryTimer?.cancel();
      },
    );
    return controller.stream;
  }

  Stream<SseEvent> _parse(Stream<Uint8List> stream) async* {
    String? eventName;
    final dataLines = <String>[];

    await for (final line
        in utf8.decoder.bind(stream).transform(const LineSplitter())) {
      if (line.isEmpty) {
        if (dataLines.isEmpty) {
          eventName = null;
          continue;
        }

        final name = eventName ?? 'message';
        final payload = dataLines.join('\n');
        eventName = null;
        dataLines.clear();

        final Object? decoded;
        try {
          decoded = jsonDecode(payload);
        } on FormatException {
          throw const ServerException(
            'The server returned an invalid event stream.',
          );
        }
        if (decoded is! Map<String, dynamic>) {
          throw const ServerException(
            'The server returned an invalid event stream.',
          );
        }
        yield SseEvent(name: name, data: decoded);
        continue;
      }

      if (line.startsWith(':')) {
        continue;
      }

      final separator = line.indexOf(':');
      final field = separator < 0 ? line : line.substring(0, separator);
      var value = separator < 0 ? '' : line.substring(separator + 1);
      if (value.startsWith(' ')) {
        value = value.substring(1);
      }

      switch (field) {
        case 'event':
          eventName = value;
        case 'data':
          dataLines.add(value);
      }
    }
  }
}
