import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:aqdy/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_header_avatar.dart';
import 'package:aqdy/features/settings/presentation/widgets/settings_profile_footer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fakes.dart';
import '../../../../helpers/localized_app.dart';
import '../../../../helpers/memory_preferences_store.dart';

Future<SettingsCubit> _loadedCubit({bool load = true}) async {
  final cubit = SettingsCubit(
    SettingsRepositoryImpl(
      FakeSettingsDataSource(),
      FakeAccountAuth(),
      const FailureMapper(),
    ),
  );
  if (load) await cubit.load();
  return cubit;
}

Widget _shell({
  required SettingsCubit cubit,
  required Widget child,
  String language = 'en',
}) {
  final locale = LocaleCubit(
    MemoryPreferencesStore(),
    fallback: Locale(language),
  );
  return BlocProvider.value(
    value: cubit,
    child: localizedApp(
      localeCubit: locale,
      home: Theme(
        data: AppTheme.light(locale.state),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  testWidgets('profile footer shows avatar, bold name, plan and gear', (
    tester,
  ) async {
    final cubit = await _loadedCubit();
    addTearDown(cubit.close);
    var taps = 0;

    await tester.pumpWidget(
      _shell(
        cubit: cubit,
        child: SettingsProfileFooter(onSettings: () => taps++),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SA'), findsOneWidget);
    expect(find.text('Sarah Al-Mansoor'), findsOneWidget);
    expect(find.text('Standard'), findsOneWidget);
    final name = tester.widget<Text>(find.text('Sarah Al-Mansoor'));
    expect(name.style?.fontWeight, FontWeight.w700);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('profile footer follows Arabic and RTL', (tester) async {
    final cubit = await _loadedCubit();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _shell(
        cubit: cubit,
        language: 'ar',
        child: SettingsProfileFooter(onSettings: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('قياسي'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('قياسي'))),
      TextDirection.rtl,
    );
  });

  testWidgets('profile footer hides until the profile is loaded', (
    tester,
  ) async {
    final cubit = await _loadedCubit(load: false);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _shell(
        cubit: cubit,
        child: SettingsProfileFooter(onSettings: () {}),
      ),
    );
    await tester.pump();

    expect(find.text('Sarah Al-Mansoor'), findsNothing);
    expect(find.text('Standard'), findsNothing);
  });

  testWidgets('header avatar shows initials and opens settings on tap', (
    tester,
  ) async {
    final cubit = await _loadedCubit();
    addTearDown(cubit.close);
    var taps = 0;

    await tester.pumpWidget(
      _shell(
        cubit: cubit,
        child: SettingsHeaderAvatar(onTap: () => taps++),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SA'), findsOneWidget);
    await tester.tap(find.byType(SettingsHeaderAvatar));
    await tester.pumpAndSettle();

    expect(taps, 1);
  });

  testWidgets('header avatar shows a person placeholder before loading', (
    tester,
  ) async {
    final cubit = await _loadedCubit(load: false);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      _shell(
        cubit: cubit,
        child: SettingsHeaderAvatar(onTap: () {}),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.person_outline), findsOneWidget);
    expect(find.text('SA'), findsNothing);
  });
}
