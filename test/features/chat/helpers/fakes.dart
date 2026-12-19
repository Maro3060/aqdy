import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/repositories/attachment_picker.dart';
import 'package:aqdy/features/chat/domain/entities/chat_event.dart';
import 'package:aqdy/features/chat/domain/entities/chat_job.dart';
import 'package:aqdy/features/chat/domain/repositories/chat_repository.dart';

const pdfAttachment = ChatAttachment(
  name: 'lease.pdf',
  mimeType: 'application/pdf',
  sizeBytes: 1_200_000,
);

const imageAttachment = ChatAttachment(
  name: 'page.jpg',
  mimeType: 'image/jpeg',
  sizeBytes: 800_000,
);

const docxAttachment = ChatAttachment(
  name: 'notes.docx',
  mimeType:
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  sizeBytes: 20_000,
);

const analysisJob = ChatJob(
  chatId: 'chat-1',
  messageId: 'assistant-1',
  jobId: 'job-1',
  kind: ChatJobKind.analysis,
);

const followUpJob = ChatJob(
  chatId: 'chat-1',
  messageId: 'assistant-2',
  jobId: 'job-2',
  kind: ChatJobKind.followUp,
);

/// Records sends and answers with queued results and prepared event streams.
/// Test double for the device file picker: returns [next] and counts calls.
class FakeAttachmentPicker implements AttachmentPicker {
  List<ChatAttachment> next = const [];
  int calls = 0;
  final sources = <AttachmentSource>[];

  @override
  Future<List<ChatAttachment>> pickAttachments({
    AttachmentSource source = AttachmentSource.device,
  }) async {
    calls++;
    sources.add(source);
    return next;
  }
}

class FakeChatRepository implements ChatRepository {
  final sendResults = <Result<ChatJob>>[];
  final streams = <String, Stream<ChatEvent>>{};
  final calls = <Map<String, Object?>>[];

  @override
  Future<Result<ChatJob>> sendMessage({
    required String? chatId,
    required String? text,
    required List<ChatAttachment> attachments,
  }) async {
    calls.add({'chatId': chatId, 'text': text, 'attachments': attachments});
    return sendResults.removeAt(0);
  }

  @override
  Stream<ChatEvent> jobEvents(String jobId) =>
      streams[jobId] ?? const Stream<ChatEvent>.empty();
}
