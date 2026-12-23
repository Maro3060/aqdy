import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/network/firebase_id_token_provider.dart';
import 'package:aqdy/core/network/sse_reader.dart';
import 'package:aqdy/core/services/notifications/push_service.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/core/services/storage/secure_store.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues(const {});
    await getIt.reset();
  });

  tearDown(() async {
    await getIt.reset();
  });

  test('registers core dependencies without initializing plugins', () async {
    await configureCoreDependencies();

    expect(getIt.isRegistered<AppConfig>(), isTrue);
    expect(getIt.isRegistered<DioExceptionMapper>(), isTrue);
    expect(getIt.isRegistered<IdTokenProvider>(), isTrue);
    expect(getIt.isRegistered<Dio>(), isTrue);
    expect(getIt.isRegistered<ApiClient>(), isTrue);
    expect(getIt.isRegistered<SseReader>(), isTrue);
    expect(getIt.isRegistered<PushClient>(), isTrue);
    expect(getIt.isRegistered<PushService>(), isTrue);
    expect(getIt.isRegistered<PreferencesStore>(), isTrue);
    expect(getIt.isRegistered<SecureStore>(), isTrue);
    expect(getIt.isRegistered<LocaleCubit>(), isTrue);
    expect(getIt.isRegistered<ThemeModeCubit>(), isTrue);
    expect(getIt<SecureStore>(), same(getIt<SecureStore>()));

    // Reaching this point without BASE_URL proves Dio was not created.
    // PreferencesStore is intentionally not resolved without its platform.
    expect(getIt<AppConfig>().hasBackend, isFalse);
    expect(getIt<AppConfig>(), same(getIt<AppConfig>()));
    expect(getIt<DioExceptionMapper>(), same(getIt<DioExceptionMapper>()));
  });

  test('resolving ApiClient without BASE_URL throws a clear error', () async {
    await configureCoreDependencies();

    expect(() => getIt<ApiClient>(), throwsStateError);
  });

  test('resolving SseReader without BASE_URL throws a clear error', () async {
    await configureCoreDependencies();

    expect(() => getIt<SseReader>(), throwsStateError);
  });
}
