import 'package:aqdy/core/error/result.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';
import 'package:aqdy/features/history/domain/repositories/history_repository.dart';

/// One `fetchChats` call recorded by [FakeHistoryRepository].
class HistoryRequest {
  const HistoryRequest({
    this.query,
    this.risks = const [],
    this.types = const [],
    this.from,
    this.to,
    this.limit = 20,
    this.cursor,
  });

  final String? query;
  final List<HistoryRisk> risks;
  final List<HistoryContractType> types;
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final String? cursor;
}

typedef HistoryFetchHandler = Future<Result<HistoryPage>> Function(
  HistoryRequest request,
);

class FakeHistoryRepository implements HistoryRepository {
  FakeHistoryRepository({
    this.page = const HistoryPage(items: []),
    this.onFetch,
    this.onDelete,
  });

  HistoryPage page;
  HistoryFetchHandler? onFetch;
  Future<Result<void>> Function(String chatId)? onDelete;

  final requests = <HistoryRequest>[];
  final deleted = <String>[];

  @override
  Future<Result<HistoryPage>> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  }) {
    final request = HistoryRequest(
      query: query,
      risks: risks,
      types: types,
      from: from,
      to: to,
      limit: limit,
      cursor: cursor,
    );
    requests.add(request);
    final handler = onFetch;
    if (handler != null) return handler(request);
    return Future.value(Result.success(page));
  }

  @override
  Future<Result<void>> deleteChat(String chatId) {
    deleted.add(chatId);
    final handler = onDelete;
    if (handler != null) return handler(chatId);
    return Future.value(const Success<void>(null));
  }
}

HistoryItem testHistoryItem(
  String id, {
  String? title,
  HistoryRisk? risk,
  HistoryContractType? type,
  DateTime? updatedAt,
}) {
  return HistoryItem(
    chatId: id,
    title: title ?? 'Title $id',
    riskLevel: risk,
    contractType: type,
    updatedAt: updatedAt ?? DateTime.utc(2026, 12, 19, 10),
  );
}
