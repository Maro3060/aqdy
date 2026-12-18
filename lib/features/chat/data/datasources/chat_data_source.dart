import 'package:aqdy/core/network/sse_event.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';

/// The chat endpoints (`docs/api-contract.md`), returning raw JSON and raw
/// server-sent events. Throws core exceptions (`ServerException`, ...).
abstract interface class ChatDataSource {
  Future<Map<String, dynamic>> sendMessage({
    String? chatId,
    String? text,
    required List<ChatAttachment> attachments,
  });

  /// `GET /v1/jobs/{job_id}/events`. The stream ends after `done` or `error`.
  Stream<SseEvent> jobEvents(String jobId);
}
