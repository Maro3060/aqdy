import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/firebase_auth_interceptor.dart';
import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:dio/dio.dart';

class DioFactory {
  const DioFactory(this._config, {this.tokenProvider});

  final AppConfig _config;
  final IdTokenProvider Function()? tokenProvider;

  Dio create() {
    // Validate the base URL before resolving any plugin-backed provider.
    final baseUrl = _config.requiredBaseUrl.toString();
    final resolvedProvider = tokenProvider?.call();
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        // Render free-tier wake-ups can take over a minute.
        receiveTimeout: const Duration(seconds: 120),
      ),
    );
    if (resolvedProvider != null) {
      dio.interceptors.add(
        FirebaseAuthInterceptor(dio: dio, tokenProvider: resolvedProvider),
      );
    }
    // Never log request/response bodies containing contracts or credentials.
    return dio;
  }
}
