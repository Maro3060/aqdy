import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/features/reminders/domain/reminders_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps reminders failures by code', () {
    expect(
      remindersErrorOf(const RemindersFailure(RemindersError.validation)),
      RemindersError.validation,
    );
    expect(
      remindersErrorOf(const RemindersFailure(RemindersError.notFound)),
      RemindersError.notFound,
    );
    expect(
      remindersErrorOf(const RemindersFailure(RemindersError.network)),
      RemindersError.network,
    );
    expect(
      remindersErrorOf(const RemindersFailure(RemindersError.generic)),
      RemindersError.generic,
    );
  });

  test('maps core failures to reminders errors', () {
    expect(
      remindersErrorOf(const NetworkFailure('offline')),
      RemindersError.network,
    );
    expect(
      remindersErrorOf(const ValidationFailure('bad')),
      RemindersError.validation,
    );
    expect(
      remindersErrorOf(const ServerFailure('bad', statusCode: 400)),
      RemindersError.validation,
    );
    expect(
      remindersErrorOf(const ServerFailure('missing', statusCode: 404)),
      RemindersError.notFound,
    );
    expect(
      remindersErrorOf(const UnknownFailure('oops')),
      RemindersError.generic,
    );
  });
}
