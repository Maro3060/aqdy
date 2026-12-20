import 'dart:typed_data';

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

  /// `GET /v1/chats/{chat_id}`: the chat with its messages and
  /// `pending_job_id`.
  Future<Map<String, dynamic>> fetchChat(String chatId);

  /// `GET /v1/analyses/{analysis_id}`: the stored analysis JSON.
  Future<Map<String, dynamic>> fetchAnalysis(String analysisId);

  /// `GET /v1/jobs/{job_id}/events`. The stream ends after `done` or `error`.
  Stream<SseEvent> jobEvents(String jobId);

  /// `GET /v1/analyses/{analysis_id}/pdf`; returns the flattened PDF bytes.
  Future<Uint8List> exportAnalysisPdf(String analysisId);
}
