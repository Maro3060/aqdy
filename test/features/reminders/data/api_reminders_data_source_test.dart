import 'package:aqdy/core/error/exceptions.dart';
import 'package:aqdy/core/network/api_client.dart';
import 'package:aqdy/features/reminders/data/datasources/api_reminders_data_source.dart';
import 'package:aqdy/features/reminders/domain/entities/contract_summary.dart';
import 'package:aqdy/features/reminders/domain/entities/key_date.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder.dart';
import 'package:aqdy/features/reminders/domain/entities/reminder_update.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeApiClient extends Fake implements ApiClient {
  final responses = <Object?>[];
  Object? error;
  int? failOnCall;
  final calls =
      <
        ({
          String method,
          String path,
          Map<String, dynamic>? query,
          Object? data,
        })
      >[];

  Future<Object?> _answer() async {
    if (error != null && (failOnCall == null || failOnCall == calls.length)) {
      throw error!;
    }
    if (responses.isEmpty) return null;
    return responses.removeAt(0);
  }

  @override
  Future<Object?> get(String path, {Map<String, dynamic>? queryParameters}) {
    calls.add((method: 'GET', path: path, query: queryParameters, data: null));
    return _answer();
  }

  @override
  Future<Object?> post(String path, {Object? data}) {
    calls.add((method: 'POST', path: path, query: null, data: data));
    return _answer();
  }

  @override
  Future<Object?> patch(String path, {Object? data}) {
    calls.add((method: 'PATCH', path: path, query: null, data: data));
    return _answer();
  }

  @override
  Future<Object?> delete(String path, {Object? data}) {
    calls.add((method: 'DELETE', path: path, query: null, data: data));
    return _answer();
  }
}

Map<String, dynamic> _reminderJson({
  String reminderId = 'r1',
  String name = 'Renewal',
  String chatId = 'chat-1',
  Object? chatTitle = 'Lease',
  String remindAt = '2027-01-15T09:00:00Z',
  bool sent = false,
  String createdAt = '2026-12-01T09:00:00Z',
}) => {
  'reminder_id': reminderId,
  'name': name,
  'chat_id': chatId,
  'chat_title': chatTitle,
  'remind_at': remindAt,
  'sent': sent,
  'created_at': createdAt,
};

void main() {
  late _FakeApiClient api;
  late ApiRemindersDataSource source;

  setUp(() {
    api = _FakeApiClient();
    source = ApiRemindersDataSource(api);
  });

  test(
    'getReminders parses items and next_cursor from GET /v1/reminders',
    () async {
      api.responses.add({
        'items': [
          _reminderJson(remindAt: '2027-01-15T11:00:00+02:00'),
          _reminderJson(
            reminderId: 'r2',
            name: 'Pay',
            chatId: 'chat-2',
            chatTitle: null,
            sent: true,
            remindAt: '2027-01-20T09:00:00Z',
          ),
        ],
        'next_cursor': 'cursor-2',
      });

      final page = await source.getReminders(
        status: ReminderStatus.upcoming,
        limit: 10,
        cursor: 'abc',
      );

      final call = api.calls.single;
      expect((call.method, call.path), ('GET', '/v1/reminders'));
      expect(call.query, {'status': 'upcoming', 'limit': 10, 'cursor': 'abc'});
      expect(page.nextCursor, 'cursor-2');
      expect(page.items, [
        Reminder(
          reminderId: 'r1',
          name: 'Renewal',
          chatId: 'chat-1',
          chatTitle: 'Lease',
          remindAt: DateTime.utc(2027, 1, 15, 9),
          sent: false,
          createdAt: DateTime.utc(2026, 12, 1, 9),
        ),
        Reminder(
          reminderId: 'r2',
          name: 'Pay',
          chatId: 'chat-2',
          chatTitle: null,
          remindAt: DateTime.utc(2027, 1, 20, 9),
          sent: true,
          createdAt: DateTime.utc(2026, 12, 1, 9),
        ),
      ]);
    },
  );

  test('getReminders omits empty cursor and limit and maps blank next_cursor to null', () async {
    api.responses.add({
      'items': [_reminderJson(chatTitle: '')],
      'next_cursor': '',
    });

    final page = await source.getReminders(
      status: ReminderStatus.past,
      cursor: '',
    );

    expect(api.calls.single.query, {'status': 'past'});
    expect(page.nextCursor, isNull);
    expect(page.items.single.chatTitle, isNull);
  });

  test('getReminders rejects malformed responses', () async {
    for (final response in <Object?>[
      'not json',
      <String, dynamic>{},
      {'items': 'not a list'},
      {
        'items': ['not a map'],
      },
      {
        'items': [_reminderJson(reminderId: '')],
      },
      {
        'items': [_reminderJson(remindAt: 'not a date')],
      },
      {
        'items': [_reminderJson(remindAt: '2027-01-15T09:00:00')],
      },
      {
        'items': [_reminderJson(createdAt: '2026-12-01T09:00:00')],
      },
      {
        'items': [_reminderJson(createdAt: '')],
      },
      {
        'items': [
          {..._reminderJson(), 'sent': 'no'},
        ],
      },
      {
        'items': [
          {..._reminderJson(), 'name': null},
        ],
      },
      {
        'items': [
          {..._reminderJson(), 'chat_id': ''},
        ],
      },
      {
        'items': [
          {..._reminderJson(), 'chat_title': 7},
        ],
      },
      {
        'items': [_reminderJson()],
        'next_cursor': 123,
      },
      {
        'items': [_reminderJson()],
        'next_cursor': ['cursor-2'],
      },
    ]) {
      api.responses.add(response);
      await expectLater(
        source.getReminders(status: ReminderStatus.upcoming),
        throwsA(isA<ServerException>()),
      );
    }
  });

  test('createReminder posts UTC remind_at to POST /v1/reminders', () async {
    api.responses.add(_reminderJson(chatTitle: null));

    final reminder = await source.createReminder(
      name: 'Renewal',
      chatId: 'chat-1',
      remindAt: DateTime.parse('2027-01-15T11:00:00+02:00'),
    );

    final call = api.calls.single;
    expect((call.method, call.path), ('POST', '/v1/reminders'));
    expect(call.data, {
      'name': 'Renewal',
      'chat_id': 'chat-1',
      'remind_at': '2027-01-15T09:00:00.000Z',
    });
    expect(
      reminder,
      Reminder(
        reminderId: 'r1',
        name: 'Renewal',
        chatId: 'chat-1',
        chatTitle: null,
        remindAt: DateTime.utc(2027, 1, 15, 9),
        sent: false,
        createdAt: DateTime.utc(2026, 12, 1, 9),
      ),
    );
  });

  test('createReminder passes endpoint exceptions through', () async {
    api.error = const ServerException('validation_failed', statusCode: 400);

    await expectLater(
      source.createReminder(
        name: 'Renewal',
        chatId: 'chat-1',
        remindAt: DateTime.utc(2027, 1, 15, 9),
      ),
      throwsA(isA<ServerException>()),
    );
  });

  test(
    'updateReminder patches only provided fields with an encoded id',
    () async {
      api.responses.add(_reminderJson(name: 'Renamed'));
      await source.updateReminder(
        reminderId: 'a b/c',
        update: const ReminderUpdate(name: 'Renamed'),
      );

      api.responses.add(_reminderJson(remindAt: '2027-02-01T09:00:00Z'));
      await source.updateReminder(
        reminderId: 'r1',
        update: ReminderUpdate(remindAt: DateTime.utc(2027, 2, 1, 9)),
      );

      api.responses.add(_reminderJson());
      await source.updateReminder(
        reminderId: 'r1',
        update: const ReminderUpdate(),
      );

      expect(api.calls, hasLength(3));
      expect(
        (api.calls[0].method, api.calls[0].path),
        ('PATCH', '/v1/reminders/a%20b%2Fc'),
      );
      expect(api.calls[0].data, {'name': 'Renamed'});
      expect(
        (api.calls[1].method, api.calls[1].path),
        ('PATCH', '/v1/reminders/r1'),
      );
      expect(api.calls[1].data, {'remind_at': '2027-02-01T09:00:00.000Z'});
      expect(api.calls[2].data, <String, dynamic>{});
    },
  );

  test(
    'deleteReminder calls DELETE /v1/reminders/{id} with an encoded id',
    () async {
      await source.deleteReminder('a b/c');

      final call = api.calls.single;
      expect((call.method, call.path), ('DELETE', '/v1/reminders/a%20b%2Fc'));
    },
  );

  test('deleteReminder passes endpoint exceptions through', () async {
    api.error = const ServerException('not_found', statusCode: 404);

    await expectLater(
      source.deleteReminder('missing'),
      throwsA(isA<ServerException>()),
    );
  });

  test('getContracts parses GET /v1/chats into contract summaries', () async {
    api.responses.add({
      'items': [
        {
          'chat_id': 'chat-1',
          'title': 'Lease',
          'risk_level': 'safe',
          'contract_type': 'rental',
          'updated_at': '2026-12-17T10:00:00Z',
        },
        {
          'chat_id': 'chat-2',
          'title': null,
          'risk_level': null,
          'contract_type': null,
          'updated_at': '2026-12-16T09:30:00Z',
        },
        {
          'chat_id': 'chat-3',
          'title': '',
          'updated_at': '2026-12-15T09:30:00Z',
        },
      ],
      'next_cursor': null,
    });

    final contracts = await source.getContracts();

    final call = api.calls.single;
    expect((call.method, call.path), ('GET', '/v1/chats'));
    expect(call.query, {'limit': 50});
    expect(contracts, const [
      ContractSummary(chatId: 'chat-1', title: 'Lease'),
      ContractSummary(chatId: 'chat-2', title: null),
      ContractSummary(chatId: 'chat-3', title: null),
    ]);
  });

  test(
    'getContracts follows next_cursor until every contract is loaded',
    () async {
      api.responses.add({
        'items': [
          {'chat_id': 'chat-1', 'title': 'Lease'},
          {'chat_id': 'chat-2', 'title': null},
        ],
        'next_cursor': 'cursor-2',
      });
      api.responses.add({
        'items': [
          {'chat_id': 'chat-3', 'title': 'Sale'},
        ],
        'next_cursor': '',
      });

      final contracts = await source.getContracts();

      expect(api.calls, hasLength(2));
      for (final call in api.calls) {
        expect((call.method, call.path), ('GET', '/v1/chats'));
      }
      expect(api.calls[0].query, {'limit': 50});
      expect(api.calls[1].query, {'limit': 50, 'cursor': 'cursor-2'});
      expect(contracts, const [
        ContractSummary(chatId: 'chat-1', title: 'Lease'),
        ContractSummary(chatId: 'chat-2', title: null),
        ContractSummary(chatId: 'chat-3', title: 'Sale'),
      ]);
    },
  );

  test('getContracts rejects malformed responses', () async {
    for (final response in <Object?>[
      'not json',
      <String, dynamic>{},
      {'items': 'not a list'},
      {
        'items': ['not a map'],
      },
      {
        'items': [
          {'title': 'No id'},
        ],
      },
      {
        'items': [
          {'chat_id': ''},
        ],
      },
      {
        'items': [
          {'chat_id': 7},
        ],
      },
      {
        'items': [
          {'chat_id': 'chat-1', 'title': 7},
        ],
      },
      {
        'items': [
          {'chat_id': 'chat-1', 'title': 'Lease'},
        ],
        'next_cursor': 123,
      },
    ]) {
      api.responses.add(response);
      await expectLater(source.getContracts(), throwsA(isA<ServerException>()));
    }
  });

  test('getContracts rejects a malformed later page', () async {
    api.responses.add({
      'items': [
        {'chat_id': 'chat-1', 'title': 'Lease'},
      ],
      'next_cursor': 'cursor-2',
    });
    api.responses.add({'items': 'not a list'});

    await expectLater(source.getContracts(), throwsA(isA<ServerException>()));
    expect(api.calls, hasLength(2));
  });

  test(
    'getContracts rejects a malformed next_cursor on a later page',
    () async {
      api.responses.add({
        'items': [
          {'chat_id': 'chat-1', 'title': 'Lease'},
        ],
        'next_cursor': 'cursor-2',
      });
      api.responses.add({
        'items': [
          {'chat_id': 'chat-2', 'title': 'Sale'},
        ],
        'next_cursor': 123,
      });

      await expectLater(source.getContracts(), throwsA(isA<ServerException>()));
      expect(api.calls, hasLength(2));
    },
  );

  test('getContracts rejects a repeated next_cursor', () async {
    api.responses.add({
      'items': [
        {'chat_id': 'chat-1', 'title': 'Lease'},
      ],
      'next_cursor': 'cursor-2',
    });
    api.responses.add({
      'items': [
        {'chat_id': 'chat-2', 'title': 'Sale'},
      ],
      'next_cursor': 'cursor-2',
    });

    await expectLater(source.getContracts(), throwsA(isA<ServerException>()));
    expect(api.calls, hasLength(2));
  });

  test(
    'getKeyDates chains chat detail to the latest analysis key_dates',
    () async {
      api.responses.add({
        'chat_id': 'chat-1',
        'title': 'Lease',
        'created_at': '2026-12-01T09:00:00Z',
        'messages': [
          {'message_id': 'm1', 'role': 'user', 'file_count': 1},
          {
            'message_id': 'm2',
            'role': 'assistant',
            'kind': 'analysis',
            'analysis_id': 'analysis-1',
          },
          {
            'message_id': 'm3',
            'role': 'assistant',
            'kind': 'follow_up',
            'md': 'text',
          },
          {
            'message_id': 'm4',
            'role': 'assistant',
            'kind': 'analysis',
            'analysis_id': 'analysis-2',
          },
        ],
        'pending_job_id': null,
      });
      api.responses.add({
        'analysis_id': 'analysis-2',
        'chat_id': 'chat-1',
        'key_dates': [
          {'label': 'Renewal', 'date': '2027-01-15', 'kind': 'renewal'},
          {'label': 'Notice', 'date': '2027-02-01', 'kind': 'notice'},
          {'label': 'Payment', 'date': '2027-03-10', 'kind': 'payment'},
          {'label': 'End', 'date': '2027-04-30', 'kind': 'end'},
        ],
      });

      final dates = await source.getKeyDates('chat-1');

      expect(api.calls.map((call) => (call.method, call.path)).toList(), [
        ('GET', '/v1/chats/chat-1'),
        ('GET', '/v1/analyses/analysis-2'),
      ]);
      expect(dates, [
        KeyDate(
          label: 'Renewal',
          date: DateTime(2027, 1, 15),
          kind: KeyDateKind.renewal,
        ),
        KeyDate(
          label: 'Notice',
          date: DateTime(2027, 2, 1),
          kind: KeyDateKind.notice,
        ),
        KeyDate(
          label: 'Payment',
          date: DateTime(2027, 3, 10),
          kind: KeyDateKind.payment,
        ),
        KeyDate(
          label: 'End',
          date: DateTime(2027, 4, 30),
          kind: KeyDateKind.end,
        ),
      ]);
    },
  );

  test(
    'getKeyDates returns empty when chat has no analysis or no key_dates',
    () async {
      api.responses.add({
        'chat_id': 'chat-1',
        'messages': [
          {'message_id': 'm1', 'role': 'user', 'file_count': 1},
        ],
      });
      expect(await source.getKeyDates('chat-1'), isEmpty);
      expect(api.calls, hasLength(1));

      api.calls.clear();
      api.responses.add({
        'chat_id': 'chat-2',
        'messages': [
          {
            'message_id': 'm1',
            'role': 'assistant',
            'kind': 'analysis',
            'analysis_id': null,
          },
        ],
      });
      expect(await source.getKeyDates('chat-2'), isEmpty);
      expect(api.calls, hasLength(1));

      api.calls.clear();
      api.responses.add({
        'chat_id': 'chat-3',
        'messages': [
          {
            'message_id': 'm1',
            'role': 'assistant',
            'kind': 'analysis',
            'analysis_id': 'a1',
          },
        ],
      });
      api.responses.add({'analysis_id': 'a1', 'key_dates': <Object?>[]});
      expect(await source.getKeyDates('chat-3'), isEmpty);
      expect(api.calls, hasLength(2));
    },
  );

  test('getKeyDates encodes ids and propagates endpoint exceptions', () async {
    api.responses.add({
      'messages': [
        {'kind': 'analysis', 'analysis_id': 'a b/c'},
      ],
    });
    api.responses.add({'key_dates': <Object?>[]});

    await source.getKeyDates('chat 1');

    expect(api.calls.map((call) => call.path).toList(), [
      '/v1/chats/chat%201',
      '/v1/analyses/a%20b%2Fc',
    ]);

    api.calls.clear();
    api.responses.add({
      'messages': [
        {'kind': 'analysis', 'analysis_id': 'missing'},
      ],
    });
    api.error = const ServerException('not_found', statusCode: 404);
    api.failOnCall = 2;

    await expectLater(
      source.getKeyDates('chat-1'),
      throwsA(
        isA<ServerException>().having(
          (error) => error.statusCode,
          'statusCode',
          404,
        ),
      ),
    );
  });

  test('getKeyDates rejects malformed responses', () async {
    Future<void> expectInvalid(List<Object?> responses) async {
      api.calls.clear();
      api.responses
        ..clear()
        ..addAll(responses);
      await expectLater(
        source.getKeyDates('chat-1'),
        throwsA(isA<ServerException>()),
      );
    }

    await expectInvalid(['not json']);
    await expectInvalid([<String, dynamic>{}]);
    await expectInvalid([
      {'messages': 'not a list'},
    ]);
    await expectInvalid([
      {
        'messages': ['not a map'],
      },
    ]);

    for (final analysis in <Object?>[
      'not json',
      <String, dynamic>{},
      {'key_dates': 'not a list'},
      {
        'key_dates': ['not a map'],
      },
      {
        'key_dates': [
          {'label': 'Bad kind', 'date': '2027-01-15', 'kind': 'expired'},
        ],
      },
      {
        'key_dates': [
          {'label': 7, 'date': '2027-01-15', 'kind': 'renewal'},
        ],
      },
    ]) {
      await expectInvalid([
        {
          'messages': [
            {'kind': 'analysis', 'analysis_id': 'analysis-1'},
          ],
        },
        analysis,
      ]);
    }
  });

  test(
    'getKeyDates skips invalid dates and keeps remaining suggestions',
    () async {
      api.responses.add({
        'messages': [
          {'kind': 'analysis', 'analysis_id': 'analysis-1'},
        ],
      });
      api.responses.add({
        'analysis_id': 'analysis-1',
        'key_dates': [
          {'label': 'Renewal', 'date': '2027-01-15', 'kind': 'renewal'},
          {'label': 'Missing date', 'kind': 'notice'},
          {'label': 'Bad date', 'date': '2027-02-30', 'kind': 'renewal'},
          {'label': 'Non-leap day', 'date': '2027-02-29', 'kind': 'renewal'},
          {'label': 'Month 13', 'date': '2027-13-01', 'kind': 'renewal'},
          {'label': 'Month 00', 'date': '2027-00-10', 'kind': 'renewal'},
          {'label': 'Day 00', 'date': '2027-03-00', 'kind': 'renewal'},
          {'label': 'Day 32', 'date': '2027-01-32', 'kind': 'renewal'},
          {'label': 'Timestamp', 'date': '2027-01-15T00:00:00Z', 'kind': 'end'},
          {'label': 'Bad format', 'date': '15/01/2027', 'kind': 'renewal'},
          {'label': 'Non-string date', 'date': 20270115, 'kind': 'end'},
          {'label': 'Payment', 'date': '2027-03-10', 'kind': 'payment'},
          {'label': 'Leap day', 'date': '2028-02-29', 'kind': 'end'},
        ],
      });

      final dates = await source.getKeyDates('chat-1');

      expect(dates, [
        KeyDate(
          label: 'Renewal',
          date: DateTime(2027, 1, 15),
          kind: KeyDateKind.renewal,
        ),
        KeyDate(
          label: 'Payment',
          date: DateTime(2027, 3, 10),
          kind: KeyDateKind.payment,
        ),
        KeyDate(
          label: 'Leap day',
          date: DateTime(2028, 2, 29),
          kind: KeyDateKind.end,
        ),
      ]);
    },
  );

  test(
    'getKeyDates returns an empty list when all dates are invalid',
    () async {
      api.responses.add({
        'messages': [
          {'kind': 'analysis', 'analysis_id': 'analysis-1'},
        ],
      });
      api.responses.add({
        'analysis_id': 'analysis-1',
        'key_dates': [
          {'label': 'Missing date', 'kind': 'renewal'},
          {'label': 'Bad date', 'date': '2027-02-30', 'kind': 'renewal'},
        ],
      });

      expect(await source.getKeyDates('chat-1'), isEmpty);
    },
  );
}
