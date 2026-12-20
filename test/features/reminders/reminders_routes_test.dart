import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/reminders/reminders_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('declares the reminders screen inside the app shell', () {
    expect(remindersRoutes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.reminders,
    ]);
  });
}
