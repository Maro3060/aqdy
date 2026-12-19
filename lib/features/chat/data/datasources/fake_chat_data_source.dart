import 'dart:async';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/sse_event.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/chat/domain/attachment_rules.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';

/// In-memory stand-in for the chat endpoints, used until the real data source
/// lands (F5).
///
/// It behaves like the contract: the first message must carry files, every
/// accepted message starts a job, and the job stream replays schema-shaped
/// `risk`, `clause`, `key_dates`, `explanation` / `answer`, `done` events.
/// The analysis content is a made-up lease used only for development.
class FakeChatDataSource implements ChatDataSource {
  FakeChatDataSource({this.eventDelay = const Duration(milliseconds: 120)});

  /// Pause before each event so the skeleton is visible in the preview.
  final Duration eventDelay;

  final _jobs = <String, List<SseEvent>>{};
  int _counter = 0;

  String _nextId(String prefix) => '$prefix-${++_counter}';

  @override
  Future<Map<String, dynamic>> sendMessage({
    String? chatId,
    String? text,
    required List<ChatAttachment> attachments,
  }) async {
    final hasText = text != null && text.trim().isNotEmpty;
    if (!hasText && attachments.isEmpty) {
      throw const ServerException('Text or files required.', statusCode: 400);
    }
    if (chatId == null && attachments.isEmpty) {
      throw const ServerException(
        'A new chat must start with files.',
        statusCode: 400,
      );
    }
    if (attachments.any((file) => !isAllowedAttachment(file))) {
      throw const ServerException('Unsupported file type.', statusCode: 415);
    }
    final totalBytes = attachments.fold<int>(
      0,
      (sum, file) => sum + file.sizeBytes,
    );
    if (attachments.length > maxAttachmentsPerMessage ||
        totalBytes > maxTotalAttachmentBytes) {
      throw const ServerException('Files are too large.', statusCode: 413);
    }

    final kind = attachments.isNotEmpty ? 'analysis' : 'follow_up';
    final resolvedChatId = chatId ?? _nextId('chat');
    final messageId = _nextId('message');
    final jobId = _nextId('job');
    final analysisId = kind == 'analysis' ? _nextId('analysis') : null;

    _jobs[jobId] = kind == 'analysis'
        ? _analysisEvents(messageId: messageId, analysisId: analysisId!)
        : _followUpEvents(messageId: messageId);

    return {
      'chat_id': resolvedChatId,
      'message_id': messageId,
      'job_id': jobId,
      'kind': kind,
    };
  }

  @override
  Stream<SseEvent> jobEvents(String jobId) async* {
    final events = _jobs[jobId];
    if (events == null) {
      yield const SseEvent(
        name: 'error',
        data: {'code': 'not_found', 'message': 'Job not found.'},
      );
      return;
    }
    for (final event in events) {
      if (eventDelay > Duration.zero) {
        await Future<void>.delayed(eventDelay);
      }
      yield event;
    }
  }

  List<SseEvent> _analysisEvents({
    required String messageId,
    required String analysisId,
  }) {
    const clauses = <Map<String, dynamic>>[
      {
        'title': 'Immediate eviction and forfeiture',
        'quote':
            'The landlord may terminate the tenancy immediately on any late '
            'payment without notice and keep the full deposit.',
        'issue':
            'There is no cure period and the penalty is disproportionate to '
            'the delay.',
        'suggestion':
            'Termination requires written notice and a 30-day cure period; '
            'any retained amount must match proven losses.',
        'severity': 'high',
        'category': 'penalty',
      },
      {
        'title': 'Uncapped tenant indemnity',
        'quote':
            'The tenant shall compensate the landlord for any and all losses '
            'arising from the use of the apartment.',
        'issue':
            'The obligation has no cap and includes indirect or consequential '
            'losses.',
        'suggestion':
            'Cap the tenant liability at the annual rent, excluding indirect '
            'or consequential losses.',
        'severity': 'medium',
        'category': 'liability',
      },
    ];

    const keyDates = <Map<String, dynamic>>[
      {'label': 'Rent payment due', 'date': '2027-01-05', 'kind': 'payment'},
      {
        'label': 'Renewal notice deadline',
        'date': '2027-05-31',
        'kind': 'notice',
      },
      {'label': 'Lease renewal', 'date': '2027-06-30', 'kind': 'renewal'},
    ];

    const explanationChunks = <String>[
      '## What the contract says\n\n',
      'The lease **heavily favors the landlord**. The tenant carries most '
          'of the risk while the landlord keeps wide powers to end the '
          'tenancy.\n\n'
          '- Eviction can happen on the first late payment.\n'
          '- The deposit can be kept without showing actual losses.\n\n',
      '### What to negotiate\n\n'
          '1. Ask for a written notice period before termination.\n'
          '2. Add a **30-day cure period** for late payment.\n'
          '3. Cap the tenant liability at the annual rent.\n',
    ];

    return [
      const SseEvent(
        name: 'risk',
        data: {
          'contract_title': 'Residential Lease Agreement',
          'contract_type': 'rental',
          'contract_language': 'en',
          'user_side': 'tenant',
          'risk_level': 'danger',
          'summary':
              'The lease shifts most obligations and penalties to the tenant, '
              'with immediate eviction and an uncapped indemnity.',
          'parties': [
            {
              'role': 'Landlord',
              'description': 'Owns the apartment and receives the rent.',
            },
            {
              'role': 'Tenant',
              'description': 'Rents the apartment and pays the monthly rent.',
            },
          ],
          'party_balance': {
            'favors': 0,
            'reason':
                'Most duties, penalties and termination rights favor the '
                'landlord.',
          },
        },
      ),
      for (final clause in clauses) SseEvent(name: 'clause', data: clause),
      const SseEvent(name: 'key_dates', data: {'key_dates': keyDates}),
      for (final chunk in explanationChunks)
        SseEvent(name: 'explanation', data: {'md': chunk}),
      SseEvent(
        name: 'done',
        data: {'analysis_id': analysisId, 'message_id': messageId},
      ),
    ];
  }

  List<SseEvent> _followUpEvents({required String messageId}) {
    return [
      const SseEvent(
        name: 'answer',
        data: {
          'md':
              'The biggest risk is the **immediate eviction** clause.\n\n'
              '- Ask for a written notice period.\n'
              '- Negotiate a **30-day cure period** before termination.\n',
        },
      ),
      const SseEvent(
        name: 'answer',
        data: {
          'md':
              '\nA deposit should only cover proven losses, so ask for an '
              'itemized statement before any deduction.\n',
        },
      ),
      SseEvent(name: 'done', data: {'message_id': messageId}),
    ];
  }
}
