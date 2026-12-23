import 'dart:io' show Platform;

import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/features/auth/auth_session.dart';
import 'package:aqdy/features/auth/data/datasources/api_profile_data_source.dart';
import 'package:aqdy/features/auth/data/datasources/fake_profile_data_source.dart';
import 'package:aqdy/features/auth/data/datasources/profile_data_source.dart';
import 'package:aqdy/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:aqdy/features/auth/data/repositories/profile_repository_impl.dart';
import 'package:aqdy/features/auth/domain/repositories/auth_repository.dart';
import 'package:aqdy/features/auth/domain/repositories/profile_repository.dart';
import 'package:aqdy/features/auth/domain/usecases/sign_in.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Registers the auth feature. Called from bootstrap.dart after the core
/// dependencies.
void registerAuthDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<AuthRepository>(
      () => FirebaseAuthRepository(
        FirebaseAuth.instance,
        // iOS has no URL scheme for the native picker yet.
        googleSignIn: Platform.isAndroid ? GoogleSignIn.instance : null,
      ),
    )
    ..registerLazySingleton(() => AuthSession(getIt()))
    // The real GET/PUT /v1/me when the app has a BASE_URL; without one
    // (frontend-only work) an in-memory fake.
    ..registerLazySingleton<ProfileDataSource>(
      () => getIt<AppConfig>().hasBackend
          ? ApiProfileDataSource(getIt())
          : FakeProfileDataSource(
              currentUid: () => FirebaseAuth.instance.currentUser?.uid,
            ),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerLazySingleton(() => SignIn(getIt(), getIt()))
    ..registerFactory(() => LoginCubit(getIt()))
    ..registerFactory(() => PasswordResetCubit(getIt()))
    ..registerFactory(
      () => SignUpCubit(
        getIt(),
        getIt(),
        getIt(),
        onProfileSaved: getIt<AuthSession>().profileSaved,
      ),
    )
    ..registerFactory(
      () => CompleteProfileCubit(
        getIt(),
        onProfileSaved: getIt<AuthSession>().profileSaved,
      ),
    );
}
