import 'dart:typed_data';

import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/network/sse_event.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/domain/entities/analysis.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/entities/chat_event.dart';
import 'package:aqdy/features/chat/domain/entities/chat_job.dart';
import 'package:aqdy/features/chat/domain/repositories/chat_repository.dart';

/// Turns the raw endpoints and SSE events into domain results and events.
class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this._source, this._mapper);

  final ChatDataSource _source;
  final FailureMapper _mapper;

  @override
  Future<Result<ChatJob>> sendMessage({
    required String? chatId,
    required String? text,
    required List<ChatAttachment> attachments,
  }) async {
    try {
      final json = await _source.sendMessage(
        chatId: chatId,
        text: text,
        attachments: attachments,
      );
      return Result.success(_toJob(json));
    } catch (error) {
      return Result.failure(ChatFailure(chatErrorCodeOf(_mapper.map(error))));
    }
  }

  @override
  Stream<ChatEvent> jobEvents(String jobId) async* {
    try {
      await for (final event in _source.jobEvents(jobId)) {
        final parsed = _parse(event);
        if (parsed == null) continue;
        yield parsed;
        if (parsed is ChatDoneEvent || parsed is ChatErrorEvent) return;
      }
    } catch (error) {
      yield ChatErrorEvent(chatErrorCodeOf(_mapper.map(error)));
    }
  }

  @override
  Future<Result<Uint8List>> exportPdf(String analysisId) async {
    try {
      final bytes = await _source.exportAnalysisPdf(analysisId);
      return Result.success(bytes);
    } catch (error) {
      return Result.failure(ChatFailure(chatErrorCodeOf(_mapper.map(error))));
    }
  }

  static ChatJob _toJob(Map<String, dynamic> json) {
    final chatId = _requiredString(json['chat_id']);
    final messageId = _requiredString(json['message_id']);
    final jobId = _requiredString(json['job_id']);
    final kind = switch (json['kind']) {
      'analysis' => ChatJobKind.analysis,
      'follow_up' => ChatJobKind.followUp,
      _ => throw const FormatException('Unknown job kind.'),
    };
    return ChatJob(
      chatId: chatId,
      messageId: messageId,
      jobId: jobId,
      kind: kind,
    );
  }

  static ChatEvent? _parse(SseEvent event) {
    final data = event.data;
    return switch (event.name) {
      'risk' => ChatRiskEvent(_parseRisk(data)),
      'clause' => ChatClauseEvent(_parseClause(data)),
      'key_dates' => ChatKeyDatesEvent(_parseKeyDates(data['key_dates'])),
      'explanation' => ChatExplanationEvent(_string(data['md'])),
      'answer' => ChatAnswerEvent(_string(data['md'])),
      'done' => ChatDoneEvent(
        analysisId: _optionalString(data['analysis_id']),
        messageId: _optionalString(data['message_id']),
      ),
      'error' => ChatErrorEvent(
        chatErrorCodeFromName(_optionalString(data['code'])),
      ),
      _ => null,
    };
  }

  static AnalysisRisk _parseRisk(Map<String, dynamic> data) {
    final parties = <Party>[];
    final rawParties = data['parties'];
    if (rawParties is List) {
      for (final entry in rawParties) {
        if (entry is Map) {
          parties.add(
            Party(
              role: _string(entry['role']),
              description: _string(entry['description']),
            ),
          );
        }
      }
    }

    final rawBalance = data['party_balance'];
    final balance = rawBalance is Map ? rawBalance : const {};
    final favoredIndex = _parseFavors(balance['favors']);

    return AnalysisRisk(
      contractTitle: _string(data['contract_title']),
      riskLevel: switch (_string(data['risk_level'])) {
        'caution' => RiskLevel.caution,
        'danger' => RiskLevel.danger,
        _ => RiskLevel.safe,
      },
      summary: _string(data['summary']),
      parties: List.unmodifiable(parties),
      partyBalance: PartyBalance(
        favoredIndex: favoredIndex,
        reason: _string(balance['reason']),
      ),
    );
  }

  static int? _parseFavors(Object? raw) {
    if (raw == 'balanced') return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  static FlaggedClause _parseClause(Map<String, dynamic> data) {
    return FlaggedClause(
      title: _string(data['title']),
      quote: _string(data['quote']),
      issue: _string(data['issue']),
      suggestion: _string(data['suggestion']),
      severity: switch (_string(data['severity'])) {
        'medium' => ClauseSeverity.medium,
        'high' => ClauseSeverity.high,
        _ => ClauseSeverity.low,
      },
      category: switch (_string(data['category'])) {
        'payment' => ClauseCategory.payment,
        'termination' => ClauseCategory.termination,
        'penalty' => ClauseCategory.penalty,
        'liability' => ClauseCategory.liability,
        'renewal' => ClauseCategory.renewal,
        'confidentiality' => ClauseCategory.confidentiality,
        'non_compete' => ClauseCategory.nonCompete,
        'jurisdiction' => ClauseCategory.jurisdiction,
        'hidden_fee' => ClauseCategory.hiddenFee,
        _ => ClauseCategory.other,
      },
    );
  }

  static List<KeyDate> _parseKeyDates(Object? raw) {
    if (raw is! List) return const [];
    final dates = <KeyDate>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      dates.add(
        KeyDate(
          label: _string(entry['label']),
          date: _string(entry['date']),
          kind: switch (_string(entry['kind'])) {
            'renewal' => KeyDateKind.renewal,
            'notice' => KeyDateKind.notice,
            'payment' => KeyDateKind.payment,
            _ => KeyDateKind.end,
          },
        ),
      );
    }
    return List.unmodifiable(dates);
  }

  static String _string(Object? value) => value is String ? value : '';

  static String? _optionalString(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static String _requiredString(Object? value) {
    if (value is String && value.isNotEmpty) return value;
    throw const FormatException('Missing required string.');
  }
}
