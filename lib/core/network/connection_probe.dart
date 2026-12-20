import 'dart:io';

import 'package:dio/dio.dart';

/// The real checks behind `ConnectionCubit`, against the app's own server only.
class ConnectionProbe {
  ConnectionProbe(this._baseUrl)
    : _dio = Dio(
        BaseOptions(
          baseUrl: _baseUrl.toString(),
          connectTimeout: _timeout,
          receiveTimeout: _timeout,
        ),
      );

  static const _timeout = Duration(seconds: 10);

  final Uri _baseUrl;
  final Dio _dio;

  Future<bool> isServerUp() async {
    try {
      await _dio.get<Object?>('/health');
      return true;
    } on DioException {
      return false;
    }
  }

  /// No internet means the server's name cannot be looked up.
  Future<bool> hasInternet() async {
    try {
      await InternetAddress.lookup(_baseUrl.host).timeout(_timeout);
      return true;
    } on Exception {
      return false;
    }
  }
}
