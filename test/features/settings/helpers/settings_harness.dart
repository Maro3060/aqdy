import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/core/theme/theme_mode_cubit.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/domain/entities/settings_profile.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/pages/settings_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/memory_preferences_store.dart';
import 'fakes.dart';

/// Pumps settings or a settings widget with fake sources, locale and theme
/// cubits at a tall surface so every section is built in the test viewport.
class SettingsHarness {
  SettingsHarness({SettingsProfile? initialProfile, String language = 'en'})
    : prefs = MemoryPreferencesStore() {
    source = FakeSettingsDataSource(initialProfile: initialProfile);
    account = FakeAccountAuth();
    localeCubit = LocaleCubit(prefs, fallback: Locale(language));
    themeCubit = ThemeModeCubit(prefs);
    cubit = SettingsCubit(
      SettingsRepositoryImpl(source, account, const FailureMapper()),
    );
  }

  final MemoryPreferencesStore prefs;
  late final FakeSettingsDataSource source;
  late final FakeAccountAuth account;
  late final LocaleCubit localeCubit;
  late final ThemeModeCubit themeCubit;
  late final SettingsCubit cubit;

  int managePlanTaps = 0;

  Future<void> pump(WidgetTester tester, {Widget? page}) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final content = page ?? SettingsPage(onManagePlan: () => managePlanTaps++);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: themeCubit),
          BlocProvider.value(value: cubit),
        ],
        child: localizedApp(
          localeCubit: localeCubit,
          home: Theme(
            data: AppTheme.light(localeCubit.state),
            child: Scaffold(body: content),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    localeCubit.close();
    themeCubit.close();
    cubit.close();
  }
}
