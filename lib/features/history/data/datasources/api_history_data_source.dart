import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';

/// [HistoryDataSource] on the real `GET /v1/chats` and
/// `DELETE /v1/chats/{chat_id}` (`docs/api-contract.md`).
class ApiHistoryDataSource implements HistoryDataSource {
  const ApiHistoryDataSource(this._api);

  static const _path = '/v1/chats';

  final ApiClient _api;

  @override
  Future<HistoryPage> fetchChats({
    String? query,
    List<HistoryRisk> risks = const [],
    List<HistoryContractType> types = const [],
    DateTime? from,
    DateTime? to,
    int limit = 20,
    String? cursor,
  }) async {
    final trimmedQuery = query?.trim();
    final response = await _api.get(
      _path,
      queryParameters: {
        if (trimmedQuery != null && trimmedQuery.isNotEmpty) 'q': trimmedQuery,
        if (risks.isNotEmpty) 'risk': risks.map((risk) => risk.name).toList(),
        if (types.isNotEmpty) 'type': types.map((type) => type.name).toList(),
        if (from != null) 'from': _formatDate(from),
        if (to != null) 'to': _formatDate(to),
        'limit': limit,
        'cursor': ?cursor,
      },
    );
    return _toPage(response);
  }

  @override
  Future<void> deleteChat(String chatId) async {
    await _api.delete('$_path/${Uri.encodeComponent(chatId)}');
  }

  /// UTC calendar day, as the contract expects (`YYYY-MM-DD`).
  static String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-$month-$day';
  }

  static HistoryPage _toPage(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const ServerException('invalid_response');
    }
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const ServerException('invalid_response');
    }

    final items = <HistoryItem>[];
    for (final raw in rawItems) {
      if (raw is! Map) {
        throw const ServerException('invalid_response');
      }
      items.add(_toItem(Map<String, dynamic>.from(raw)));
    }

    final rawCursor = json['next_cursor'];
    return HistoryPage(
      items: List.unmodifiable(items),
      nextCursor: rawCursor is String && rawCursor.isNotEmpty
          ? rawCursor
          : null,
    );
  }

  static HistoryItem _toItem(Map<String, dynamic> json) {
    final chatId = json['chat_id'];
    final rawUpdatedAt = json['updated_at'];
    final updatedAt = rawUpdatedAt is String
        ? DateTime.tryParse(rawUpdatedAt)
        : null;
    if (chatId is! String || chatId.isEmpty || updatedAt == null) {
      throw const ServerException('invalid_response');
    }

    final rawTitle = json['title'];
    return HistoryItem(
      chatId: chatId,
      updatedAt: updatedAt,
      title: rawTitle is String && rawTitle.isNotEmpty ? rawTitle : null,
      riskLevel: historyRiskFromName(_optionalString(json['risk_level'])),
      contractType: historyContractTypeFromName(
        _optionalString(json['contract_type']),
      ),
    );
  }

  static String? _optionalString(Object? value) =>
      value is String && value.isNotEmpty ? value : null;
}
