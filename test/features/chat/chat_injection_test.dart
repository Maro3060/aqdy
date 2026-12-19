import 'package:aqdy/features/chat/chat_injection.dart';
import 'package:aqdy/features/chat/chat_routes.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/fake_chat_data_source.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_attachment_picker.dart';
import 'package:aqdy/features/chat/data/datasources/file_picker_pdf_saver.dart';
import 'package:aqdy/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/domain/repositories/chat_repository.dart';
import 'package:aqdy/features/chat/domain/repositories/pdf_file_saver.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

void main() {
  test('registers the fake source, repository and cubit factory', () {
    final getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);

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

  test('declares the chat route inside the shell', () {
    expect(chatRoutes.whereType<GoRoute>().map((route) => route.path), [
      AppRoutes.chat,
    ]);
  });
}
