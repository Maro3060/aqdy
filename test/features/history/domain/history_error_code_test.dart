import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps core failures to history error codes', () {
    expect(
      historyErrorCodeOf(const ServerFailure('bad', statusCode: 400)),
      HistoryErrorCode.validationFailed,
    );
    expect(
      historyErrorCodeOf(const ServerFailure('auth', statusCode: 401)),
      HistoryErrorCode.unauthorized,
    );
    expect(
      historyErrorCodeOf(const ServerFailure('gone', statusCode: 404)),
      HistoryErrorCode.notFound,
    );
    expect(
      historyErrorCodeOf(const ServerFailure('boom', statusCode: 500)),
      HistoryErrorCode.unknown,
    );
    expect(
      historyErrorCodeOf(const ValidationFailure('bad')),
      HistoryErrorCode.validationFailed,
    );
    expect(
      historyErrorCodeOf(const NetworkFailure('offline')),
      HistoryErrorCode.network,
    );
    expect(
      historyErrorCodeOf(const CacheFailure('cache')),
      HistoryErrorCode.unknown,
    );
    expect(
      historyErrorCodeOf(const UnknownFailure('unknown')),
      HistoryErrorCode.unknown,
    );
  });
}
