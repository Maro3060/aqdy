import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:aqdy/core/network/connection_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _Handler extends ErrorInterceptorHandler {
  @override
  void next(DioException err) {}
}

void main() {
  late bool serverUp;
  late bool hasInternet;
  late int probes;
  late ConnectionCubit cubit;

  setUp(() {
    serverUp = true;
    hasInternet = true;
    probes = 0;
    cubit = ConnectionCubit(
      isServerUp: () async {
        probes++;
        return serverUp;
      },
      hasInternet: () async => hasInternet,
      recheckEvery: const Duration(milliseconds: 5),
    );
    addTearDown(cubit.close);
  });

  test('starts online', () => expect(cubit.state, ConnectionStatus.online));

  test('a server that answers is online', () async {
    await cubit.check();
    expect(cubit.state, ConnectionStatus.online);
  });

  test('no answer without internet is offline', () async {
    serverUp = false;
    hasInternet = false;
    await cubit.check();
    expect(cubit.state, ConnectionStatus.offline);
  });

  test('no answer with internet is serverDown', () async {
    serverUp = false;
    await cubit.check();
    expect(cubit.state, ConnectionStatus.serverDown);
  });

  test('checks again by itself until the server is back', () async {
    serverUp = false;
    await cubit.check();
    final back = cubit.stream.firstWhere((s) => s == ConnectionStatus.online);
    serverUp = true;
    await back.timeout(const Duration(seconds: 5));
  });

  test('checks at the same time share one probe', () async {
    await Future.wait([cubit.check(), cubit.check()]);
    expect(probes, 1);
  });

  group('ConnectionInterceptor', () {
    DioException error(DioExceptionType type, {int? status}) {
      final options = RequestOptions(path: '/v1/me');
      return DioException(
        requestOptions: options,
        type: type,
        response: status == null
            ? null
            : Response(requestOptions: options, statusCode: status),
      );
    }

    for (final (type, status) in [
      (DioExceptionType.connectionError, null),
      (DioExceptionType.connectionTimeout, null),
      (DioExceptionType.receiveTimeout, null),
      (DioExceptionType.badResponse, 503),
    ]) {
      test('$type $status checks the connection', () {
        ConnectionInterceptor(cubit)
            .onError(error(type, status: status), _Handler());
        expect(probes, 1);
      });
    }

    test('an answered or cancelled request does not check', () {
      ConnectionInterceptor(cubit)
        ..onError(error(DioExceptionType.badResponse, status: 403), _Handler())
        ..onError(error(DioExceptionType.cancel), _Handler());
      expect(probes, 0);
    });
  });
}
