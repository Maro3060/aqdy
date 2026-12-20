import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/history/data/datasources/history_data_source.dart';
import 'package:aqdy/features/history/domain/entities/history_item.dart';
import 'package:aqdy/features/history/domain/entities/history_page.dart';

/// In-memory stand-in for `/v1/chats`, used when the app has no BASE_URL
/// (frontend-only work).
///
/// It behaves like the contract: newest first, search, repeatable risk/type
/// filters, inclusive UTC date days, cursor paging and cascade-free delete
/// (the fake has no related rows). The analyses are made-up development data.
class FakeHistoryDataSource implements HistoryDataSource {
  FakeHistoryDataSource({DateTime? now})
    : _items = _seed(now ?? DateTime.utc(2026, 12, 19, 12));

  final List<HistoryItem> _items;

  static List<HistoryItem> _seed(DateTime now) => [
    HistoryItem(
      chatId: 'chat-1',
      title: 'Commercial Lease Agreement',
      riskLevel: HistoryRisk.danger,
      contractType: HistoryContractType.rental,
      updatedAt: now.subtract(const Duration(hours: 2)),
    ),
    HistoryItem(
      chatId: 'chat-2',
      title: 'Employment Contract',
      riskLevel: HistoryRisk.caution,
      contractType: HistoryContractType.employment,
      updatedAt: now.subtract(const Duration(days: 1)),
    ),
    HistoryItem(
      chatId: 'chat-3',
      title: 'Freelance Services Agreement',
      riskLevel: HistoryRisk.safe,
      contractType: HistoryContractType.service,
      updatedAt: now.subtract(const Duration(days: 3)),
    ),
    HistoryItem(
      chatId: 'chat-4',
      title: 'Mutual NDA',
      riskLevel: HistoryRisk.safe,
      contractType: HistoryContractType.nda,
      updatedAt: now.subtract(const Duration(days: 5)),
    ),
    HistoryItem(
      chatId: 'chat-5',
      title: 'Residential Tenancy Contract',
      riskLevel: null,
      contractType: null,
      updatedAt: now.subtract(const Duration(days: 8)),
    ),
  ];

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
    if (limit < 1 || limit > 50) {
      throw const ServerException('validation_failed', statusCode: 400);
    }

    final trimmed = query?.trim().toLowerCase() ?? '';
    final filtered = _items.where((item) {
      final title = item.title?.toLowerCase() ?? '';
      if (trimmed.isNotEmpty && !title.contains(trimmed)) return false;
      if (risks.isNotEmpty && !risks.contains(item.riskLevel)) return false;
      if (types.isNotEmpty && !types.contains(item.contractType)) return false;
      final day = _utcDay(item.updatedAt);
      if (from != null && day.isBefore(_calendarDay(from))) return false;
      if (to != null &&
          !day.isBefore(_calendarDay(to).add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList()..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final offset = _offsetFrom(cursor);
    if (offset > filtered.length) {
      throw const ServerException('validation_failed', statusCode: 400);
    }
    final requestedEnd = offset + limit;
    final end = requestedEnd < filtered.length ? requestedEnd : filtered.length;
    final page = filtered.sublist(offset, end);
    return HistoryPage(
      items: List.unmodifiable(page),
      nextCursor: end < filtered.length ? 'offset:$end' : null,
    );
  }

  @override
  Future<void> deleteChat(String chatId) async {
    final index = _items.indexWhere((item) => item.chatId == chatId);
    if (index < 0) {
      throw const ServerException('not_found', statusCode: 404);
    }
    _items.removeAt(index);
  }

  static int _offsetFrom(String? cursor) {
    if (cursor == null || cursor.isEmpty) return 0;
    if (!cursor.startsWith('offset:')) {
      throw const ServerException('validation_failed', statusCode: 400);
    }
    final offset = int.tryParse(cursor.substring('offset:'.length));
    if (offset == null || offset < 0) {
      throw const ServerException('validation_failed', statusCode: 400);
    }
    return offset;
  }

  static DateTime _utcDay(DateTime value) {
    final utc = value.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day);
  }

  /// Uses the calendar date as given, matching the API's `YYYY-MM-DD` days.
  static DateTime _calendarDay(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}
