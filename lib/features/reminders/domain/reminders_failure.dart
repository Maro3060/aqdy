import 'package:aqdy/core/error/failures.dart';

enum RemindersError { validation, notFound, network, generic }

/// Maps any core or reminders failure to the code the UI shows.
RemindersError remindersErrorOf(Failure failure) => switch (failure) {
  RemindersFailure(:final code) => code,
  NetworkFailure() => RemindersError.network,
  ValidationFailure() => RemindersError.validation,
  ServerFailure(:final statusCode) when statusCode == 400 =>
    RemindersError.validation,
  ServerFailure(:final statusCode) when statusCode == 404 =>
    RemindersError.notFound,
  _ => RemindersError.generic,
};

/// A reminders request or response failure. The message is only the code
/// name, never contract or reminder text.
final class RemindersFailure extends Failure {
  const RemindersFailure(this.code) : super('reminders');

  final RemindersError code;

  @override
  List<Object?> get props => [code];
}
