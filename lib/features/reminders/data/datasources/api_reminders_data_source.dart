import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';

/// [RemindersDataSource] on the real `/v1/reminders` endpoints, plus
/// `GET /v1/chats`, `GET /v1/chats/{chat_id}` and
/// `GET /v1/analyses/{analysis_id}` for the form's contract suggestions
/// (`docs/api-contract.md`).
class ApiRemindersDataSource implements RemindersDataSource {
  const ApiRemindersDataSource(this._api);

  static const _remindersPath = '/v1/reminders';
  static const _chatsPath = '/v1/chats';
  static const _analysesPath = '/v1/analyses';
  static const _contractsLimit = 50;

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  final ApiClient _api;

  @override
  Future<ReminderPage> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  }) async {
    final response = await _api.get(
      _remindersPath,
      queryParameters: {
        'status': status.name,
        'limit': ?limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _toPage(response);
  }

  @override
  Future<Reminder> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) async {
    final response = await _api.post(
      _remindersPath,
      data: {
        'name': name,
        'chat_id': chatId,
        'remind_at': _formatUtc(remindAt),
      },
    );
    return _toReminder(response);
  }

  @override
  Future<Reminder> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  }) async {
    final name = update.name;
    final remindAt = update.remindAt;
    final response = await _api.patch(
      '$_remindersPath/${Uri.encodeComponent(reminderId)}',
      data: {
        'name': ?name,
        if (remindAt != null) 'remind_at': _formatUtc(remindAt),
      },
    );
    return _toReminder(response);
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    await _api.delete('$_remindersPath/${Uri.encodeComponent(reminderId)}');
  }

  @override
  Future<List<ContractSummary>> getContracts() async {
    final contracts = <ContractSummary>[];
    final seenCursors = <String>{};
    String? cursor;
    while (true) {
      final response = await _api.get(
        _chatsPath,
        queryParameters: {'limit': _contractsLimit, 'cursor': ?cursor},
      );
      final page = _toContractPage(response);
      contracts.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor == null) break;
      if (!seenCursors.add(cursor)) _invalidResponse();
    }
    return List.unmodifiable(contracts);
  }

  /// No endpoint returns a chat's key dates directly: read the chat to find
  /// its latest analysis message, then read that analysis's stored JSON.
  @override
  Future<List<KeyDate>> getKeyDates(String chatId) async {
    final chat = await _api.get('$_chatsPath/${Uri.encodeComponent(chatId)}');
    final analysisId = _latestAnalysisId(chat);
    if (analysisId == null) return const [];

    final analysis = await _api.get(
      '$_analysesPath/${Uri.encodeComponent(analysisId)}',
    );
    return _toKeyDates(analysis);
  }

  static String _formatUtc(DateTime value) => value.toUtc().toIso8601String();

  static Never _invalidResponse() =>
      throw const ServerException('invalid_response');

  static ReminderPage _toPage(Object? json) {
    if (json is! Map) _invalidResponse();
    final map = Map<String, dynamic>.from(json);
    final rawItems = map['items'];
    if (rawItems is! List) _invalidResponse();

    final items = <Reminder>[];
    for (final raw in rawItems) {
      items.add(_toReminder(raw));
    }

    return ReminderPage(
      items: List.unmodifiable(items),
      nextCursor: _parseNextCursor(map['next_cursor']),
    );
  }

  static String? _parseNextCursor(Object? raw) {
    if (raw == null) return null;
    if (raw is! String) _invalidResponse();
    return raw.isEmpty ? null : raw;
  }

  static Reminder _toReminder(Object? json) {
    if (json is! Map) _invalidResponse();
    final map = Map<String, dynamic>.from(json);

    final reminderId = map['reminder_id'];
    final name = map['name'];
    final chatId = map['chat_id'];
    final sent = map['sent'];
    final remindAt = _parseDateTime(map['remind_at']);
    final createdAt = _parseDateTime(map['created_at']);
    if (reminderId is! String ||
        reminderId.isEmpty ||
        name is! String ||
        name.isEmpty ||
        chatId is! String ||
        chatId.isEmpty ||
        sent is! bool) {
      _invalidResponse();
    }

    final rawTitle = map['chat_title'];
    if (rawTitle != null && rawTitle is! String) _invalidResponse();
    return Reminder(
      reminderId: reminderId,
      name: name,
      chatId: chatId,
      chatTitle: rawTitle is String && rawTitle.isNotEmpty ? rawTitle : null,
      remindAt: remindAt,
      sent: sent,
      createdAt: createdAt,
    );
  }

  static DateTime _parseDateTime(Object? raw) {
    if (raw is! String) _invalidResponse();
    final parsed = DateTime.tryParse(raw);
    // API timestamps are UTC; a timestamp without an explicit zone (parsed as
    // local time) is malformed and must not be silently shifted.
    if (parsed == null || !parsed.isUtc) _invalidResponse();
    return parsed;
  }

  static ({List<ContractSummary> items, String? nextCursor}) _toContractPage(
    Object? json,
  ) {
    if (json is! Map) _invalidResponse();
    final map = Map<String, dynamic>.from(json);
    final rawItems = map['items'];
    if (rawItems is! List) _invalidResponse();

    final contracts = <ContractSummary>[];
    for (final raw in rawItems) {
      if (raw is! Map) _invalidResponse();
      final item = Map<String, dynamic>.from(raw);
      final chatId = item['chat_id'];
      if (chatId is! String || chatId.isEmpty) _invalidResponse();
      final rawTitle = item['title'];
      if (rawTitle != null && rawTitle is! String) _invalidResponse();
      contracts.add(
        ContractSummary(
          chatId: chatId,
          title: rawTitle is String && rawTitle.isNotEmpty ? rawTitle : null,
        ),
      );
    }
    return (
      items: List<ContractSummary>.unmodifiable(contracts),
      nextCursor: _parseNextCursor(map['next_cursor']),
    );
  }

  static String? _latestAnalysisId(Object? json) {
    if (json is! Map) _invalidResponse();
    final map = Map<String, dynamic>.from(json);
    final rawMessages = map['messages'];
    if (rawMessages is! List) _invalidResponse();

    String? latest;
    for (final raw in rawMessages) {
      if (raw is! Map) _invalidResponse();
      final message = Map<String, dynamic>.from(raw);
      if (message['kind'] != 'analysis') continue;
      final analysisId = message['analysis_id'];
      if (analysisId is String && analysisId.isNotEmpty) {
        latest = analysisId;
      }
    }
    return latest;
  }

  static List<KeyDate> _toKeyDates(Object? json) {
    if (json is! Map) _invalidResponse();
    final map = Map<String, dynamic>.from(json);
    final rawDates = map['key_dates'];
    if (rawDates is! List) _invalidResponse();

    final dates = <KeyDate>[];
    for (final raw in rawDates) {
      if (raw is! Map) _invalidResponse();
      final item = Map<String, dynamic>.from(raw);
      final date = _parseLocalDate(item['date']);
      if (date == null) continue;
      final label = item['label'];
      if (label is! String) _invalidResponse();
      final kind = switch (item['kind']) {
        'renewal' => KeyDateKind.renewal,
        'notice' => KeyDateKind.notice,
        'payment' => KeyDateKind.payment,
        'end' => KeyDateKind.end,
        _ => _invalidResponse(),
      };
      dates.add(KeyDate(label: label, date: date, kind: kind));
    }
    return List.unmodifiable(dates);
  }

  /// Date-only `YYYY-MM-DD`, returned at local midnight as the domain expects,
  /// or null when the value is missing or not a real calendar date.
  static DateTime? _parseLocalDate(Object? raw) {
    if (raw is! String || !_datePattern.hasMatch(raw)) return null;
    final year = int.parse(raw.substring(0, 4));
    final month = int.parse(raw.substring(5, 7));
    final day = int.parse(raw.substring(8, 10));
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}
