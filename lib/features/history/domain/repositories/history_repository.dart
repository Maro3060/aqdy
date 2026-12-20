import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/core/error/failures.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';

/// Every history failure the drawer shows text for.
enum HistoryErrorCode {
  validationFailed,
  unauthorized,
  notFound,
  network,
  unknown,
}

/// Maps a core failure to the code the history UI localizes.
HistoryErrorCode historyErrorCodeOf(Failure failure) => switch (failure) {
  ServerFailure(statusCode: 400) => HistoryErrorCode.validationFailed,
  ServerFailure(statusCode: 401) => HistoryErrorCode.unauthorized,
  ServerFailure(statusCode: 404) => HistoryErrorCode.notFound,
  NetworkFailure() => HistoryErrorCode.network,
  ValidationFailure() => HistoryErrorCode.validationFailed,
  _ => HistoryErrorCode.unknown,
};

/// The history endpoints (`docs/api-contract.md`), returning domain pages.
abstract interface class HistoryRepository {
  /// `GET /v1/chats`: newest first, with search, repeatable risk/type filters,
  /// UTC calendar-day dates and cursor paging.
  Future<Result<HistoryPage>> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  });

  /// `DELETE /v1/chats/{chat_id}`; the server cascades messages, analyses,
  /// reminders and notifications.
  Future<Result<void>> deleteChat(String chatId);
}
