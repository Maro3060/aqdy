import 'dart:async';

import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:dio/dio.dart';

/// Checks the connection when a request fails without an answer from Flask.
class ConnectionInterceptor extends Interceptor {
  ConnectionInterceptor(this._connection);

  final ConnectionCubit _connection;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final unreachable = switch (err.type) {
      DioExceptionType.cancel => false,
      // The host answers these when the server behind it is down.
      DioExceptionType.badResponse => const {
        502,
        503,
        504,
      }.contains(err.response?.statusCode),
      _ => true,
    };
    if (unreachable) unawaited(_connection.check());
    handler.next(err);
  }
}
