import 'dart:async';

import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/domain/entities/analysis.dart';
import 'package:aqdy/features/chat/domain/entities/chat_attachment.dart';
import 'package:aqdy/features/chat/domain/entities/chat_event.dart';
import 'package:aqdy/features/chat/domain/entities/chat_message.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:aqdy/features/chat/presentation/cubit/chat_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

final _now = DateTime(2026, 12, 18, 10, 42);

const _risk = AnalysisRisk(
  contractTitle: 'Lease',
  riskLevel: RiskLevel.danger,
  summary: 'One sided.',
  parties: [
    Party(role: 'Landlord', description: 'Owns the flat.'),
    Party(role: 'Tenant', description: 'Rents the flat.'),
  ],
  partyBalance: PartyBalance(favoredIndex: 0, reason: 'Favors landlord.'),
);

const _clause = FlaggedClause(
  title: 'Eviction',
  quote: 'Immediate eviction.',
  issue: 'No notice.',
  suggestion: 'Add notice.',
  severity: ClauseSeverity.high,
  category: ClauseCategory.termination,
);

void main() {
  late FakeChatRepository repository;
  late ChatCubit cubit;

  setUp(() {
    repository = FakeChatRepository();
    cubit = ChatCubit(repository, now: () => _now);
  });

  tearDown(() => cubit.close());

  group('attachments', () {
    test('valid files are queued and can be removed', () {
      cubit.attach(const [pdfAttachment, imageAttachment]);
      expect(cubit.state.pendingAttachments, const [
        pdfAttachment,
        imageAttachment,
      ]);

      cubit.removeAttachment(pdfAttachment);
      expect(cubit.state.pendingAttachments, const [imageAttachment]);
    });

    test('an unsupported file is rejected and nothing is added', () {
      cubit.attach(const [pdfAttachment, docxAttachment]);
      expect(cubit.state.pendingAttachments, isEmpty);
      expect(cubit.state.composerIssue, ComposerIssue.unsupportedAttachment);
    });

    test('too many files are rejected', () {
      for (var i = 0; i < 10; i++) {
        cubit.attach([
          ChatAttachment(
            name: 'page_$i.jpg',
            mimeType: 'image/jpeg',
            sizeBytes: 100,
          ),
        ]);
      }
      expect(cubit.state.pendingAttachments, hasLength(10));

      cubit.attach(const [
        ChatAttachment(
          name: 'extra.jpg',
          mimeType: 'image/jpeg',
          sizeBytes: 100,
        ),
      ]);
      expect(cubit.state.pendingAttachments, hasLength(10));
      expect(cubit.state.composerIssue, ComposerIssue.tooManyAttachments);
    });

    test('too large files are rejected', () {
      cubit.attach(const [
        ChatAttachment(
          name: 'huge.pdf',
          mimeType: 'application/pdf',
          sizeBytes: 21 * 1024 * 1024,
        ),
      ]);
      expect(cubit.state.pendingAttachments, isEmpty);
      expect(cubit.state.composerIssue, ComposerIssue.tooLargeAttachment);
    });
  });

  group('send', () {
    test('empty message is ignored', () async {
      await cubit.send(text: '   ');
      expect(repository.calls, isEmpty);
      expect(cubit.state.messages, isEmpty);
      expect(cubit.state.isBusy, isFalse);
    });

    test('a new chat can send text without a file', () async {
      repository.sendResults.add(const Result.success(followUpJob));
      repository.streams[followUpJob.jobId] = Stream.fromIterable(const [
        ChatDoneEvent(messageId: 'assistant-2'),
      ]);

      await cubit.send(text: ' Check this ');

      expect(repository.calls.single['chatId'], isNull);
      expect(repository.calls.single['text'], 'Check this');
      expect(repository.calls.single['attachments'], const []);
      expect(cubit.state.chatId, 'chat-1');
      expect(cubit.state.composerIssue, isNull);
      expect(cubit.state.isBusy, isFalse);
      final user = cubit.state.messages.first as UserMessage;
      expect(user.text, 'Check this');
      expect(user.attachments, const []);
      expect(cubit.state.messages.last, isA<FollowUpMessage>());
    });

    test('a failed send keeps the user message and sets the code', () async {
      repository.sendResults.add(
        const Result.failure(ChatFailure(ChatErrorCode.planLimitReached)),
      );
      cubit.attach(const [pdfAttachment]);

      await cubit.send(text: ' Check this ');

      expect(repository.calls.single['chatId'], isNull);
      expect(repository.calls.single['text'], 'Check this');
      expect(cubit.state.chatId, isNull);
      expect(cubit.state.isBusy, isFalse);
      expect(cubit.state.pendingAttachments, isEmpty);
      expect(cubit.state.errorCode, ChatErrorCode.planLimitReached);
      final user = cubit.state.messages.single as UserMessage;
      expect(user.text, 'Check this');
      expect(user.attachments, const [pdfAttachment]);
      expect(user.createdAt, _now);
    });

    test('streams an analysis into a complete message', () async {
      repository.sendResults.add(const Result.success(analysisJob));
      final controller = StreamController<ChatEvent>();
      addTearDown(controller.close);
      repository.streams[analysisJob.jobId] = controller.stream;
      cubit.attach(const [pdfAttachment]);

      final sending = cubit.send(text: 'Review this');
      await pumpEventQueue();

      expect(repository.calls.single['attachments'], const [pdfAttachment]);
      expect(cubit.state.isBusy, isTrue);
      expect(cubit.state.chatId, 'chat-1');
      expect(cubit.state.messages, hasLength(2));
      expect(cubit.state.messages.first, isA<UserMessage>());
      var assistant = cubit.state.messages.last as AnalysisMessage;
      expect(assistant.draft.risk, isNull);
      expect(assistant.isComplete, isFalse);

      controller.add(const ChatRiskEvent(_risk));
      await pumpEventQueue();
      assistant = cubit.state.messages.last as AnalysisMessage;
      expect(assistant.draft.risk, _risk);

      controller.add(const ChatClauseEvent(_clause));
      controller.add(const ChatKeyDatesEvent([]));
      await pumpEventQueue();
      assistant = cubit.state.messages.last as AnalysisMessage;
      expect(assistant.draft.clauses, const [_clause]);
      expect(assistant.draft.keyDates, const []);
      expect(assistant.draft.clausesComplete, isTrue);

      controller.add(const ChatExplanationEvent('First '));
      controller.add(const ChatExplanationEvent('second.'));
      await pumpEventQueue();
      assistant = cubit.state.messages.last as AnalysisMessage;
      expect(assistant.draft.explanationMd, 'First second.');

      controller.add(
        const ChatDoneEvent(analysisId: 'analysis-1', messageId: 'assistant-1'),
      );
      await pumpEventQueue();
      await sending;

      assistant = cubit.state.messages.last as AnalysisMessage;
      expect(assistant.isComplete, isTrue);
      expect(assistant.analysisId, 'analysis-1');
      expect(cubit.state.isBusy, isFalse);
      expect(cubit.state.errorCode, isNull);
    });

    test('streams follow-up answers into a complete bubble', () async {
      // First message opens the chat with an analysis.
      repository.sendResults.add(const Result.success(analysisJob));
      repository.streams[analysisJob.jobId] = Stream.fromIterable(const [
        ChatDoneEvent(analysisId: 'analysis-1', messageId: 'assistant-1'),
      ]);
      cubit.attach(const [pdfAttachment]);
      await cubit.send(text: 'Review this');
      expect(cubit.state.chatId, 'chat-1');

      repository.sendResults.add(const Result.success(followUpJob));
      final controller = StreamController<ChatEvent>();
      addTearDown(controller.close);
      repository.streams[followUpJob.jobId] = controller.stream;

      final sending = cubit.send(text: 'What about the deposit?');
      await pumpEventQueue();

      expect(repository.calls.last['chatId'], 'chat-1');
      expect(repository.calls.last['attachments'], const []);
      expect(cubit.state.messages.last, isA<FollowUpMessage>());
      expect(cubit.state.isBusy, isTrue);

      controller.add(const ChatAnswerEvent('First '));
      controller.add(const ChatAnswerEvent('answer.'));
      await pumpEventQueue();
      var answer = cubit.state.messages.last as FollowUpMessage;
      expect(answer.markdown, 'First answer.');
      expect(answer.isComplete, isFalse);

      controller.add(const ChatDoneEvent(messageId: 'assistant-2'));
      await pumpEventQueue();
      await sending;

      answer = cubit.state.messages.last as FollowUpMessage;
      expect(answer.isComplete, isTrue);
      expect(cubit.state.isBusy, isFalse);
    });

    test('a job error removes the partial answer and sets the code', () async {
      repository.sendResults.add(const Result.success(analysisJob));
      final controller = StreamController<ChatEvent>();
      addTearDown(controller.close);
      repository.streams[analysisJob.jobId] = controller.stream;
      cubit.attach(const [pdfAttachment]);

      final sending = cubit.send(text: 'Review this');
      await pumpEventQueue();
      controller.add(const ChatRiskEvent(_risk));
      controller.add(const ChatErrorEvent(ChatErrorCode.aiFailed));
      await pumpEventQueue();
      await sending;

      expect(cubit.state.messages, hasLength(1));
      expect(cubit.state.messages.single, isA<UserMessage>());
      expect(cubit.state.errorCode, ChatErrorCode.aiFailed);
      expect(cubit.state.isBusy, isFalse);
    });

    test('a stream that closes without done fails with unknown', () async {
      repository.sendResults.add(const Result.success(analysisJob));
      repository.streams[analysisJob.jobId] = const Stream.empty();
      cubit.attach(const [pdfAttachment]);

      await cubit.send(text: 'Review this');

      expect(cubit.state.messages, hasLength(1));
      expect(cubit.state.errorCode, ChatErrorCode.unknown);
      expect(cubit.state.isBusy, isFalse);
    });

    test('a send while streaming is ignored', () async {
      repository.sendResults.add(const Result.success(analysisJob));
      final controller = StreamController<ChatEvent>();
      addTearDown(controller.close);
      repository.streams[analysisJob.jobId] = controller.stream;
      cubit.attach(const [pdfAttachment]);

      final sending = cubit.send(text: 'First');
      await pumpEventQueue();
      final messagesBefore = cubit.state.messages;

      await cubit.send(text: 'Second');

      expect(repository.calls, hasLength(1));
      expect(cubit.state.messages, messagesBefore);

      controller.add(
        const ChatDoneEvent(analysisId: 'analysis-1', messageId: 'assistant-1'),
      );
      await pumpEventQueue();
      await sending;
      expect(cubit.state.isBusy, isFalse);
    });
  });
}
