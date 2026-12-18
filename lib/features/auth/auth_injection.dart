import 'package:aqdy/core/error/failure_mapper.dart';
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

/// Registers the auth feature. Called from bootstrap.dart after the core
/// dependencies (proposal for hh11909).
void registerAuthDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<AuthRepository>(
      () => FirebaseAuthRepository(FirebaseAuth.instance),
    )
    // A2 replaces this with the data source on the real GET/PUT /v1/me.
    ..registerLazySingleton<ProfileDataSource>(
      () => FakeProfileDataSource(
        currentUid: () => FirebaseAuth.instance.currentUser?.uid,
      ),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt(), const FailureMapper()),
    )
    ..registerLazySingleton(() => SignIn(getIt(), getIt()))
    ..registerFactory(() => LoginCubit(getIt()))
    ..registerFactory(() => PasswordResetCubit(getIt()))
    ..registerFactory(() => SignUpCubit(getIt(), getIt(), getIt()))
    ..registerFactory(() => CompleteProfileCubit(getIt()));
}
