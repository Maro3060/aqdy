import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/features/reminders/data/datasources/reminders_data_source.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_page.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:aqdy/features/reminders/domain/reminder_validation.dart';

/// In-memory stand-in for `/v1/reminders`, `/v1/chats` and the key dates of
/// their analyses until the real endpoints are wired.
///
/// It behaves like the contract: future-only `remind_at`, 1-100 character
/// names, unknown chats and reminders are 404, a new `remind_at` makes a sent
/// reminder upcoming again, and lists are sorted and paged.
class FakeRemindersDataSource implements RemindersDataSource {
  FakeRemindersDataSource({
    List<ContractSummary> contracts = const [],
    List<Reminder> reminders = const [],
    Map<String, List<KeyDate>> keyDatesByChat = const {},
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    for (final contract in contracts) {
      _contracts[contract.chatId] = contract.title;
    }
    for (final reminder in reminders) {
      _reminders[reminder.reminderId] = reminder;
    }
    keyDatesByChat.forEach((chatId, dates) {
      _keyDates[chatId] = List.of(dates);
    });
  }

  static const _defaultLimit = 20;
  static const _maxLimit = 50;

  final DateTime Function() _clock;
  final _contracts = <String, String?>{};
  final _reminders = <String, Reminder>{};
  final _keyDates = <String, List<KeyDate>>{};
  int _nextId = 1;

  DateTime get _now => _clock().toUtc();

  @override
  Future<ReminderPage> getReminders({
    required ReminderStatus status,
    String? cursor,
    int? limit,
  }) async {
    final pageSize = limit ?? _defaultLimit;
    if (pageSize < 1 || pageSize > _maxLimit) _validationFailed();

    var offset = 0;
    if (cursor != null && cursor.isNotEmpty) {
      final parsed = int.tryParse(cursor);
      if (parsed == null || parsed < 0) _validationFailed();
      offset = parsed;
    }

    final items =
        _reminders.values
            .where(
              (reminder) => status == ReminderStatus.upcoming
                  ? !reminder.sent
                  : reminder.sent,
            )
            .map(_withCurrentTitle)
            .toList()
          ..sort((a, b) {
            final byTime = status == ReminderStatus.upcoming
                ? a.remindAt.compareTo(b.remindAt)
                : b.remindAt.compareTo(a.remindAt);
            if (byTime != 0) return byTime;
            final byCreated = a.createdAt.compareTo(b.createdAt);
            if (byCreated != 0) return byCreated;
            return a.reminderId.compareTo(b.reminderId);
          });

    final page = items.skip(offset).take(pageSize).toList();
    final nextOffset = offset + page.length;
    return ReminderPage(
      items: page,
      nextCursor: nextOffset < items.length ? '$nextOffset' : null,
    );
  }

  @override
  Future<Reminder> createReminder({
    required String name,
    required String chatId,
    required DateTime remindAt,
  }) async {
    final cleanName = _validateName(name);
    final when = _validateFuture(remindAt);
    if (chatId.trim().isEmpty) _validationFailed();
    if (!_contracts.containsKey(chatId)) _notFound();

    final id = _newId();
    final reminder = Reminder(
      reminderId: id,
      name: cleanName,
      chatId: chatId,
      chatTitle: _contracts[chatId],
      remindAt: when,
      sent: false,
      createdAt: _now,
    );
    _reminders[id] = reminder;
    return _withCurrentTitle(reminder);
  }

  @override
  Future<Reminder> updateReminder({
    required String reminderId,
    required ReminderUpdate update,
  }) async {
    final current = _reminders[reminderId];
    if (current == null) _notFound();
    if (update.isEmpty) _validationFailed();

    var next = current;
    if (update.name != null) {
      final cleanName = _validateName(update.name!);
      next = _copy(next, name: cleanName);
    }
    if (update.remindAt != null) {
      final when = _validateFuture(update.remindAt!);
      next = _copy(next, remindAt: when, sent: false);
    }
    _reminders[reminderId] = next;
    return _withCurrentTitle(next);
  }

  @override
  Future<void> deleteReminder(String reminderId) async {
    if (_reminders.remove(reminderId) == null) _notFound();
  }

  @override
  Future<List<ContractSummary>> getContracts() async => [
    for (final entry in _contracts.entries)
      ContractSummary(chatId: entry.key, title: entry.value),
  ];

  @override
  Future<List<KeyDate>> getKeyDates(String chatId) async {
    if (!_contracts.containsKey(chatId) && !_keyDates.containsKey(chatId)) {
      _notFound();
    }
    return List.of(_keyDates[chatId] ?? const []);
  }

  String _newId() {
    while (_reminders.containsKey('fake-reminder-$_nextId')) {
      _nextId++;
    }
    return 'fake-reminder-${_nextId++}';
  }

  String _validateName(String name) {
    if (validateReminderName(name) != null) _validationFailed();
    return name.trim();
  }

  DateTime _validateFuture(DateTime remindAt) {
    final when = remindAt.toUtc();
    if (validateReminderDateTime(when, _now) != null) _validationFailed();
    return when;
  }

  Reminder _withCurrentTitle(Reminder reminder) {
    if (!_contracts.containsKey(reminder.chatId)) return reminder;
    return Reminder(
      reminderId: reminder.reminderId,
      name: reminder.name,
      chatId: reminder.chatId,
      chatTitle: _contracts[reminder.chatId],
      remindAt: reminder.remindAt,
      sent: reminder.sent,
      createdAt: reminder.createdAt,
    );
  }

  Reminder _copy(
    Reminder reminder, {
    String? name,
    DateTime? remindAt,
    bool? sent,
  }) => Reminder(
    reminderId: reminder.reminderId,
    name: name ?? reminder.name,
    chatId: reminder.chatId,
    chatTitle: reminder.chatTitle,
    remindAt: remindAt ?? reminder.remindAt,
    sent: sent ?? reminder.sent,
    createdAt: reminder.createdAt,
  );

  Never _validationFailed() =>
      throw const ServerException('validation_failed', statusCode: 400);

  Never _notFound() =>
      throw const ServerException('not_found', statusCode: 404);
}
