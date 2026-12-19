import 'package:aqdy/core/config/app_config.dart';
import 'package:aqdy/core/locale/locale_cubit.dart';
import 'package:aqdy/core/network/dio_exception_mapper.dart';
import 'package:aqdy/core/network/sse_reader.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:aqdy/features/chat/chat_injection.dart';
import 'package:aqdy/features/chat/chat_routes.dart';
import 'package:aqdy/features/chat/data/datasources/api_chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/fake_chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_attachment_picker.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_pdf_saver.dart';
import 'package:aqdy/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/domain/repositories/chat_repository.dart';
import 'package:aqdy/features/chat/domain/repositories/pdf_file_saver.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/memory_preferences_store.dart';

void main() {
  GetIt setUpGetIt({String baseUrl = ''}) {
    final getIt = GetIt.asNewInstance();
    final dio = Dio(
      BaseOptions(baseUrl: baseUrl.isEmpty ? 'http://localhost' : baseUrl),
    );
    getIt
      ..registerSingleton(
        AppConfig.resolve(environmentName: 'dev', rawBaseUrl: baseUrl),
      )
      ..registerSingleton(const DioExceptionMapper())
      ..registerSingleton(dio)
      ..registerSingleton(SseReader(dio, const DioExceptionMapper()))
      ..registerSingleton(LocaleCubit(MemoryPreferencesStore()));
    addTearDown(dio.close);
    addTearDown(getIt.reset);
    return getIt;
  }

  test('registers the fake source when no backend is configured', () {
    final getIt = setUpGetIt();

    registerChatDependencies(getIt);

    expect(getIt<ChatDataSource>(), isA<FakeChatDataSource>());
    expect(getIt<ChatRepository>(), isA<ChatRepositoryImpl>());
    expect(getIt<AttachmentPicker>(), isA<FilePickerAttachmentPicker>());
    expect(getIt<PdfFileSaver>(), isA<FilePickerPdfSaver>());
    expect(getIt.isRegistered<ChatCubit>(), isTrue);
    final first = getIt<ChatCubit>();
    final second = getIt<ChatCubit>();
    expect(identical(first, second), isFalse);
    first.close();
    second.close();
  });

  test('registers the real API source when BASE_URL is set', () {
    final getIt = setUpGetIt(baseUrl: 'http://10.0.2.2:5000');

    registerChatDependencies(getIt);

    expect(getIt<ChatDataSource>(), isA<ApiChatDataSource>());
    final cubit = getIt<ChatCubit>();
    expect(cubit, isA<ChatCubit>());
    cubit.close();
  });

  test('declares the chat route inside the shell', () {
    expect(chatRoutes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.chat,
    ]);
  });
}
