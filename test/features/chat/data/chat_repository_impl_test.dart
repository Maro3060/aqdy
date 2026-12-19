import 'dart:typed_data';

import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/error/failure_mapper.dart';
import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/network/sse_event.dart';
import 'package:aqdy/features/chat/data/datasources/chat_data_source.dart';
import 'package:aqdy/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/domain/entities/analysis.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/entities/chat_event.dart';
import 'package:aqdy/features/chat/domain/entities/chat_job.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _StubSource implements ChatDataSource {
  Map<String, dynamic>? sendResponse;
  Object? sendError;
  Stream<SseEvent> events = const Stream<SseEvent>.empty();
  Map<String, Object?>? lastSend;
  String? lastJobId;
  Uint8List? exportResponse;
  Object? exportError;
  String? lastExportAnalysisId;

  @override
  Future<Map<String, dynamic>> sendMessage({
    String? chatId,
    String? text,
    required List<ChatAttachment> attachments,
  }) async {
    lastSend = {'chatId': chatId, 'text': text, 'attachments': attachments};
    if (sendError != null) throw sendError!;
    return sendResponse!;
  }

  @override
  Stream<SseEvent> jobEvents(String jobId) {
    lastJobId = jobId;
    return events;
  }

  @override
  Future<Uint8List> exportAnalysisPdf(String analysisId) async {
    lastExportAnalysisId = analysisId;
    if (exportError != null) throw exportError!;
    return exportResponse!;
  }
}

void main() {
  late _StubSource source;
  late ChatRepositoryImpl repository;

  setUp(() {
    source = _StubSource();
    repository = ChatRepositoryImpl(source, const FailureMapper());
  });

  group('sendMessage', () {
    const response = {
      'chat_id': 'chat-1',
      'message_id': 'message-1',
      'job_id': 'job-1',
      'kind': 'analysis',
    };

    test('returns the job and passes the arguments through', () async {
      source.sendResponse = response;

      final result = await repository.sendMessage(
        chatId: 'chat-1',
        text: 'Check this',
        attachments: const [pdfAttachment],
      );

      expect(
        result,
        const Result.success(
          ChatJob(
            chatId: 'chat-1',
            messageId: 'message-1',
            jobId: 'job-1',
            kind: ChatJobKind.analysis,
          ),
        ),
      );
      expect(source.lastSend, {
        'chatId': 'chat-1',
        'text': 'Check this',
        'attachments': const [pdfAttachment],
      });
    });

    test('parses a follow-up job kind', () async {
      source.sendResponse = {
        'chat_id': 'chat-1',
        'message_id': 'message-2',
        'job_id': 'job-2',
        'kind': 'follow_up',
      };

      final result = await repository.sendMessage(
        chatId: 'chat-1',
        text: 'What now?',
        attachments: const [],
      );

      expect(
        result,
        const Result.success(
          ChatJob(
            chatId: 'chat-1',
            messageId: 'message-2',
            jobId: 'job-2',
            kind: ChatJobKind.followUp,
          ),
        ),
      );
    });

    test('maps HTTP statuses and network errors to chat codes', () async {
      final cases = <(Object, ChatErrorCode)>[
        (
          ServerException('bad', statusCode: 400),
          ChatErrorCode.validationFailed,
        ),
        (ServerException('bad', statusCode: 401), ChatErrorCode.unauthorized),
        (
          ServerException('bad', statusCode: 403),
          ChatErrorCode.planLimitReached,
        ),
        (ServerException('bad', statusCode: 404), ChatErrorCode.notFound),
        (ServerException('bad', statusCode: 413), ChatErrorCode.fileTooLarge),
        (
          ServerException('bad', statusCode: 415),
          ChatErrorCode.invalidFileType,
        ),
        (ServerException('bad', statusCode: 429), ChatErrorCode.rateLimited),
        (ServerException('bad', statusCode: 500), ChatErrorCode.internal),
        (NetworkException('offline'), ChatErrorCode.network),
        (StateError('unexpected'), ChatErrorCode.unknown),
      ];

      for (final (error, expectedCode) in cases) {
        source.sendError = error;
        final result = await repository.sendMessage(
          chatId: null,
          text: 'hi',
          attachments: const [],
        );
        expect(
          result,
          Result<ChatJob>.failure(ChatFailure(expectedCode)),
          reason: '$error',
        );
      }
    });

    test('a malformed 202 body becomes an unknown failure', () async {
      source.sendResponse = {'chat_id': '', 'kind': 'analysis'};

      final result = await repository.sendMessage(
        chatId: null,
        text: 'hi',
        attachments: const [],
      );

      expect(
        result,
        const Result<ChatJob>.failure(ChatFailure(ChatErrorCode.unknown)),
      );
    });
  });

  group('jobEvents', () {
    test('parses analysis events in order into typed domain events', () async {
      source.events = Stream.fromIterable(const [
        SseEvent(
          name: 'risk',
          data: {
            'contract_title': 'Lease',
            'contract_type': 'rental',
            'contract_language': 'en',
            'user_side': 'tenant',
            'risk_level': 'danger',
            'summary': 'One sided lease.',
            'parties': [
              {'role': 'Landlord', 'description': 'Owns the flat.'},
              {'role': 'Tenant', 'description': 'Rents the flat.'},
            ],
            'party_balance': {'favors': 0, 'reason': 'Favors the landlord.'},
          },
        ),
        SseEvent(
          name: 'clause',
          data: {
            'title': 'Late payment penalty',
            'quote': 'A late fee applies.',
            'issue': 'The fee is too high.',
            'suggestion': 'Cap the fee at 2%.',
            'severity': 'high',
            'category': 'hidden_fee',
          },
        ),
        SseEvent(
          name: 'key_dates',
          data: {
            'key_dates': [
              {'label': 'Renewal', 'date': '2027-06-30', 'kind': 'renewal'},
            ],
          },
        ),
        SseEvent(name: 'explanation', data: {'md': 'First '}),
        SseEvent(name: 'explanation', data: {'md': 'second.'}),
        SseEvent(
          name: 'done',
          data: {'analysis_id': 'analysis-1', 'message_id': 'msg-1'},
        ),
        // Anything after a terminal event is ignored.
        SseEvent(name: 'answer', data: {'md': 'ignored'}),
      ]);

      final events = await repository.jobEvents('job-1').toList();

      expect(source.lastJobId, 'job-1');
      expect(events, hasLength(6));
      final risk = (events[0] as ChatRiskEvent).risk;
      expect(risk.contractTitle, 'Lease');
      expect(risk.riskLevel, RiskLevel.danger);
      expect(risk.summary, 'One sided lease.');
      expect(risk.parties.map((p) => p.role), ['Landlord', 'Tenant']);
      expect(risk.partyBalance.favoredIndex, 0);
      expect(risk.favoredRole, 'Landlord');
      expect(risk.partyBalance.reason, 'Favors the landlord.');

      final clause = (events[1] as ChatClauseEvent).clause;
      expect(clause.title, 'Late payment penalty');
      expect(clause.quote, 'A late fee applies.');
      expect(clause.issue, 'The fee is too high.');
      expect(clause.suggestion, 'Cap the fee at 2%.');
      expect(clause.severity, ClauseSeverity.high);
      expect(clause.category, ClauseCategory.hiddenFee);

      final keyDates = (events[2] as ChatKeyDatesEvent).keyDates;
      expect(keyDates, hasLength(1));
      expect(keyDates.single.label, 'Renewal');
      expect(keyDates.single.date, '2027-06-30');
      expect(keyDates.single.kind, KeyDateKind.renewal);

      expect((events[3] as ChatExplanationEvent).md, 'First ');
      expect((events[4] as ChatExplanationEvent).md, 'second.');
      expect(
        events[5],
        const ChatDoneEvent(analysisId: 'analysis-1', messageId: 'msg-1'),
      );
    });

    test('parses balanced party_balance and missing lists', () async {
      source.events = Stream.fromIterable(const [
        SseEvent(
          name: 'risk',
          data: {
            'risk_level': 'safe',
            'party_balance': {'favors': 'balanced', 'reason': 'Even terms.'},
          },
        ),
        SseEvent(name: 'key_dates', data: {'key_dates': []}),
        SseEvent(name: 'done', data: {}),
      ]);

      final events = await repository.jobEvents('job-1').toList();

      final risk = (events.first as ChatRiskEvent).risk;
      expect(risk.riskLevel, RiskLevel.safe);
      expect(risk.partyBalance.isBalanced, isTrue);
      expect(risk.parties, isEmpty);
      expect((events[1] as ChatKeyDatesEvent).keyDates, isEmpty);
      expect(events[2], const ChatDoneEvent());
    });

    test('parses follow-up answers and error events', () async {
      source.events = Stream.fromIterable(const [
        SseEvent(name: 'answer', data: {'md': 'Hello '}),
        SseEvent(name: 'answer', data: {'md': 'world'}),
        SseEvent(name: 'error', data: {'code': 'ai_failed', 'message': 'x'}),
        SseEvent(name: 'done', data: {}),
      ]);

      final events = await repository.jobEvents('job-1').toList();

      expect(events, const [
        ChatAnswerEvent('Hello '),
        ChatAnswerEvent('world'),
        ChatErrorEvent(ChatErrorCode.aiFailed),
      ]);
    });

    test('ignores unknown event names', () async {
      source.events = Stream.fromIterable(const [
        SseEvent(name: 'message', data: {'status': 'running'}),
        SseEvent(name: 'done', data: {}),
      ]);

      final events = await repository.jobEvents('job-1').toList();

      expect(events, const [ChatDoneEvent()]);
    });

    test('stream failures become ChatErrorEvent', () async {
      source.events = Stream<SseEvent>.error(
        const ServerException('down', statusCode: 500),
      );
      expect(await repository.jobEvents('job-1').toList(), const [
        ChatErrorEvent(ChatErrorCode.internal),
      ]);

      source.events = Stream<SseEvent>.error(const NetworkException('offline'));
      expect(await repository.jobEvents('job-1').toList(), const [
        ChatErrorEvent(ChatErrorCode.network),
      ]);
    });
  });

  group('exportPdf', () {
    test('returns the downloaded bytes and passes the analysis id', () async {
      final bytes = Uint8List.fromList([37, 80, 68, 70]);
      source.exportResponse = bytes;

      final result = await repository.exportPdf('analysis-1');

      expect(source.lastExportAnalysisId, 'analysis-1');
      expect(result, Result.success(bytes));
    });

    test('maps HTTP and network failures to chat codes', () async {
      final cases = <(Object, ChatErrorCode)>[
        (
          ServerException('limit', statusCode: 403),
          ChatErrorCode.planLimitReached,
        ),
        (ServerException('missing', statusCode: 404), ChatErrorCode.notFound),
        (NetworkException('offline'), ChatErrorCode.network),
        (StateError('unexpected'), ChatErrorCode.unknown),
      ];

      for (final (error, expectedCode) in cases) {
        source.exportError = error;
        final result = await repository.exportPdf('analysis-1');
        expect(
          result,
          Result<Uint8List>.failure(ChatFailure(expectedCode)),
          reason: '$error',
        );
      }
    });
  });
}
