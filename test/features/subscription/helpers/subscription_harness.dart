import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/subscription/data/repositories/subscription_repository_impl.dart';
import 'package:aqdy/features/subscription/domain/entities/subscription_plan.dart';
import 'package:aqdy/features/subscription/presentation/cubit/subscription_cubit.dart';
import 'package:aqdy/features/subscription/presentation/pages/subscription_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_preferences_store.dart';
import 'fakes.dart';

/// Pumps the subscription page with a fake source, locale cubit and a tall
/// surface so the whole page is laid out in tests.
class SubscriptionHarness {
  SubscriptionHarness({
    String language = 'en',
    bool pro = false,
    ThemeData? theme,
  }) : prefs = MemoryPreferencesStore() {
    source = FakeSubscriptionDataSource(
      initialPlan: pro ? samplePlan.copyWith(plan: PlanTier.pro) : null,
    );
    localeCubit = LocaleCubit(prefs, fallback: Locale(language));
    cubit = SubscriptionCubit(
      SubscriptionRepositoryImpl(source, const FailureMapper()),
    );
    this.theme = theme ?? AppTheme.light(localeCubit.state);
  }

  final MemoryPreferencesStore prefs;
  late final FakeSubscriptionDataSource source;
  late final LocaleCubit localeCubit;
  late final SubscriptionCubit cubit;
  late final ThemeData theme;
  int planChangedTaps = 0;

  Future<void> pump(WidgetTester tester, {Widget? page}) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final content =
        page ?? SubscriptionPage(onPlanChanged: () => planChangedTaps++);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: localizedApp(
          localeCubit: localeCubit,
          home: Theme(
            data: theme,
            child: Scaffold(body: content),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    localeCubit.close();
    cubit.close();
  }
}
