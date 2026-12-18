import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/auth/auth_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('declares login, sign-up and complete profile', () {
    expect(authRoutes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.login,
      AppRoutes.signup,
      AppRoutes.completeProfile,
    ]);
  });
}
