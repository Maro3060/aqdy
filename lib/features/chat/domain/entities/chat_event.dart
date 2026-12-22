import 'package:aqdy/features/chat/domain/chat_failure.dart';
import 'package:aqdy/features/chat/domain/entities/analysis.dart';
import 'package:equatable/equatable.dart';

/// One typed event of a job's SSE stream (`docs/api-contract.md`).
sealed class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

/// `risk`: the analysis overview.
final class ChatRiskEvent extends ChatEvent {
  const ChatRiskEvent(this.risk);

  final AnalysisRisk risk;

  @override
  List<Object?> get props => [risk];
}

/// `clause`: one flagged clause (0..n events).
final class ChatClauseEvent extends ChatEvent {
  const ChatClauseEvent(this.clause);

  final FlaggedClause clause;

  @override
  List<Object?> get props => [clause];
}

/// `key_dates`: the whole key dates list.
final class ChatKeyDatesEvent extends ChatEvent {
  const ChatKeyDatesEvent(this.keyDates);

  final List<KeyDate> keyDates;

  @override
  List<Object?> get props => [keyDates];
}

/// `explanation`: the next Markdown chunk of an analysis.
final class ChatExplanationEvent extends ChatEvent {
  const ChatExplanationEvent(this.md);

  final String md;

  @override
  List<Object?> get props => [md];
}

/// `answer`: the next Markdown chunk of a follow-up.
final class ChatAnswerEvent extends ChatEvent {
  const ChatAnswerEvent(this.md);

  final String md;

  @override
  List<Object?> get props => [md];
}

/// A reconnect happened and the server will replay the job's events.
final class ChatReconnectEvent extends ChatEvent {
  const ChatReconnectEvent();
}

/// `done`: the job finished.
final class ChatDoneEvent extends ChatEvent {
  const ChatDoneEvent({this.analysisId, this.messageId});

  final String? analysisId;
  final String? messageId;

  @override
  List<Object?> get props => [analysisId, messageId];
}

/// `error` event or a failed stream.
final class ChatErrorEvent extends ChatEvent {
  const ChatErrorEvent(this.code, {this.retryAt});

  final ChatErrorCode code;

  /// When the Gemini quota resets, for [ChatErrorCode.quotaExhausted].
  final DateTime? retryAt;

  @override
  List<Object?> get props => [code, retryAt];
}
