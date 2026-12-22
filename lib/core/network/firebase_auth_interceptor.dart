import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:dio/dio.dart';

/// Adds the Firebase ID token and retries a `401` once with a fresh token.
class FirebaseAuthInterceptor extends Interceptor {
  FirebaseAuthInterceptor({required this.dio, required this.tokenProvider});

  static const _retriedKey = 'aqdy.firebaseAuthRetried';

  final Dio dio;
  final IdTokenProvider tokenProvider;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_retriedKey] == true) {
      handler.next(options);
      return;
    }

    try {
      final token = await tokenProvider.getIdToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (_) {
      // Send the request without a token and let the backend answer.
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 || options.extra[_retriedKey] == true) {
      handler.next(err);
      return;
    }

    String? token;
    try {
      token = await tokenProvider.getIdToken(forceRefresh: true);
    } catch (_) {
      handler.next(err);
      return;
    }
    if (token == null || token.isEmpty) {
      handler.next(err);
      return;
    }

    options.extra[_retriedKey] = true;
    options.headers['Authorization'] = 'Bearer $token';
    // FormData is single-use (finalized on send); clone it before retrying.
    final data = options.data;
    if (data is FormData) {
      options.data = data.clone();
    }
    try {
      final response = await dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}
