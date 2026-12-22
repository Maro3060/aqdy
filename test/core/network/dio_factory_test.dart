import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/network/dio_factory.dart';
import 'package:aqdy/core/network/firebase_auth_interceptor.dart';
import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('creates Dio with the configured URL and timeouts', () {
    final config = AppConfig.resolve(
      environmentName: 'dev',
      rawBaseUrl: 'https://dev.example.test',
    );

    final dio = DioFactory(config).create();
    addTearDown(() => dio.close());

    expect(dio.options.baseUrl, 'https://dev.example.test');
    expect(dio.options.connectTimeout, const Duration(seconds: 15));
    expect(dio.options.sendTimeout, const Duration(seconds: 30));
    expect(dio.options.receiveTimeout, const Duration(seconds: 120));
  });

  test('throws when networking is used without a backend', () {
    final config = AppConfig.resolve(environmentName: 'dev');

    expect(() => DioFactory(config).create(), throwsStateError);
  });

  test('installs one auth interceptor when a token provider is supplied', () {
    final config = AppConfig.resolve(
      environmentName: 'dev',
      rawBaseUrl: 'https://dev.example.test',
    );
    var resolutions = 0;

    final dio = DioFactory(
      config,
      tokenProvider: () {
        resolutions++;
        return const _FixedIdTokenProvider();
      },
    ).create();
    addTearDown(() => dio.close());

    expect(dio.interceptors.whereType<FirebaseAuthInterceptor>(), hasLength(1));
    expect(resolutions, 1);
  });

  test('validates the base URL before resolving the token provider', () {
    final config = AppConfig.resolve(environmentName: 'dev');
    var resolved = false;

    expect(
      () => DioFactory(
        config,
        tokenProvider: () {
          resolved = true;
          return const _FixedIdTokenProvider();
        },
      ).create(),
      throwsStateError,
    );
    expect(resolved, isFalse);
  });
}

final class _FixedIdTokenProvider implements IdTokenProvider {
  const _FixedIdTokenProvider();

  @override
  Future<String?> getIdToken({bool forceRefresh = false}) async => 'token';
}
