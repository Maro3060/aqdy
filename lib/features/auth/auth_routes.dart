import 'package:aqdy/core/di/injection.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/domain/entities/sign_in_outcome.dart';
import 'package:aqdy/features/auth/presentation/cubit/complete_profile_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/login_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/password_reset_cubit.dart';
import 'package:aqdy/features/auth/presentation/cubit/sign_up_cubit.dart';
import 'package:aqdy/features/auth/presentation/pages/complete_profile_page.dart';
import 'package:aqdy/features/auth/presentation/pages/login_page.dart';
import 'package:aqdy/features/auth/presentation/pages/sign_up_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Proposed as `AppRoutes.completeProfile`; this constant then points at it.
const completeProfilePath = '/complete-profile';

/// The auth screens, full screen outside the app shell. app.dart passes them
/// to `AppRouter(standaloneRoutes: ...)` (proposal for hh11909).
final List<RouteBase> authRoutes = [
  GoRoute(
    path: AppRoutes.login,
    builder: (context, state) => MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<LoginCubit>()),
        BlocProvider(create: (_) => getIt<PasswordResetCubit>()),
      ],
      child: LoginPage(
        onSignedIn: (outcome) => _goAfterSignIn(context, outcome),
        onGoToSignUp: () => context.go(AppRoutes.signup),
      ),
    ),
  ),
  GoRoute(
    path: AppRoutes.signup,
    builder: (context, state) => BlocProvider(
      create: (_) => getIt<SignUpCubit>(),
      child: SignUpPage(
        onSignedIn: (outcome) => _goAfterSignIn(context, outcome),
        onGoToLogin: () => context.go(AppRoutes.login),
      ),
    ),
  ),
  GoRoute(
    path: completeProfilePath,
    builder: (context, state) => BlocProvider(
      create: (_) => getIt<CompleteProfileCubit>(),
      child: CompleteProfilePage(
        initialName: state.extra as String?,
        onDone: (outcome) => _goAfterSignIn(context, outcome),
      ),
    ),
  ),
];

void _goAfterSignIn(BuildContext context, SignInOutcome outcome) =>
    switch (outcome.destination) {
      AuthDestination.home => context.go(AppRoutes.chat),
      AuthDestination.completeProfile => context.go(
        completeProfilePath,
        extra: outcome.prefillName,
      ),
    };
