// TEMPORARY demo entrypoint for manually checking the chat screen on a device
// (EN + AR, light + dark, typing -> streaming -> done).
// Run with:
//   flutter run -t lib/features/chat/chat_preview.dart
// Not part of the app. Delete after verification.
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/l10n/l10n.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/services/storage/preferences_store.dart';
import 'package:aqdy/core/theme/app_theme.dart';
import 'package:aqdy/features/chat/data/datasources/fake_chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_attachment_picker.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_pdf_saver.dart';
import 'package:aqdy/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/pages/chat_page.dart';
import 'package:aqdy/shared/widgets/app_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final localeCubit = LocaleCubit(_PreviewPreferencesStore());
  await localeCubit.load();
  final cubit = ChatCubit(
    ChatRepositoryImpl(FakeChatDataSource(), const FailureMapper()),
    const FilePickerPdfSaver(),
  );
  runApp(_ChatPreview(localeCubit: localeCubit, cubit: cubit));
}

class _ChatPreview extends StatelessWidget {
  const _ChatPreview({required this.localeCubit, required this.cubit});

  final LocaleCubit localeCubit;
  final ChatCubit cubit;

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: localeCubit,
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp(
          title: 'Chat preview',
          locale: locale,
          supportedLocales: LocaleCubit.supportedLocales,
          localizationsDelegates: [
            ...featureL10nDelegates,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          home: BlocProvider.value(
            value: cubit,
            child: const AppShell(
              child: ChatPage(attachmentPicker: FilePickerAttachmentPicker()),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewPreferencesStore implements PreferencesStore {
  final _values = <String, Object>{};

  @override
  Future<bool?> getBool(String key) async => _values[key] as bool?;

  @override
  Future<int?> getInt(String key) async => _values[key] as int?;

  @override
  Future<String?> getString(String key) async => _values[key] as String?;

  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _values[key] = value;

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}
