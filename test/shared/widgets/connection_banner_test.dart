import 'dart:async';

import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/connection_cubit.dart';
import 'package:aqdy/shared/widgets/connection_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late bool serverUp;
  late bool hasInternet;
  late ConnectionCubit cubit;

  Future<void> pump(WidgetTester tester, {String language = 'en'}) async {
    cubit = ConnectionCubit(
      isServerUp: () async => serverUp,
      hasInternet: () async => hasInternet,
    );
    addTearDown(() => unawaited(cubit.close()));
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        supportedLocales: LocaleCubit.supportedLocales,
        localizationsDelegates: [
          ...featureL10nDelegates,
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => BlocProvider.value(
          value: cubit,
          child: ConnectionBanner(child: child!),
        ),
        home: const Scaffold(body: TextField()),
      ),
    );
  }

  testWidgets('hidden while online', (tester) async {
    await pump(tester);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('offline and server down have their own text', (tester) async {
    await pump(tester);
    serverUp = false;
    hasInternet = false;
    await cubit.check();
    await tester.pumpAndSettle();
    expect(find.text('No internet connection'), findsOneWidget);

    hasInternet = true;
    await cubit.check();
    await tester.pumpAndSettle();
    expect(find.text("Can't reach the server"), findsOneWidget);
    unawaited(cubit.close()); // Stops the recheck timer.
  });

  testWidgets('retry hides it once back and the screen keeps its state', (
    tester,
  ) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'draft');
    serverUp = false;
    hasInternet = false;
    await cubit.check();
    await tester.pumpAndSettle();

    serverUp = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsNothing);
    expect(find.text('draft'), findsOneWidget);
  });

  testWidgets('Arabic', (tester) async {
    await pump(tester, language: 'ar');
    serverUp = false;
    hasInternet = false;
    await cubit.check();
    await tester.pumpAndSettle();
    expect(find.text('لا يوجد اتصال بالإنترنت'), findsOneWidget);
    unawaited(cubit.close()); // Stops the recheck timer.
  });

  setUp(() {
    serverUp = true;
    hasInternet = true;
  });
}
