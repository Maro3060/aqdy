import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';

/// The history endpoints (`docs/api-contract.md`), returning domain pages.
///
/// Throws core exceptions (`ServerException`, ...) like the other data
/// sources; the repository maps them to [Result]s.
abstract interface class HistoryDataSource {
  /// `GET /v1/chats`.
  Future<HistoryPage> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  });

  /// `DELETE /v1/chats/{chat_id}`.
  Future<void> deleteChat(String chatId);
}
