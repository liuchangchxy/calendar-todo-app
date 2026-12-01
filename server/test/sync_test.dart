import 'dart:convert';

import 'package:dayspark_contracts/dayspark_contracts.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:dayspark_server/server.dart';
import 'package:test/test.dart';

Uri _uri(String path) => Uri.parse('http://localhost$path');

Future<Response> _request(
  Handler handler,
  String method,
  String path, {
  Map<String, Object?>? body,
  String? rawBody,
  String? token,
}) async {
  return await handler(
    Request(
      method,
      _uri(path),
      headers: {
        if (body != null || rawBody != null) 'content-type': 'application/json',
        if (token != null) 'authorization': 'Bearer $token',
      },
      body: rawBody ?? (body == null ? null : jsonEncode(body)),
    ),
  );
}

Future<Map<String, dynamic>> _json(Response response) async {
  return jsonDecode(await response.readAsString()) as Map<String, dynamic>;
}

Future<Map<String, String>> _register(AppServer app, String email) async {
  final response = await _request(
    app.handler,
    'POST',
    '/auth/register',
    body: {'email': email, 'password': 'password123'},
  );
  expect(response.statusCode, 201, reason: 'register must succeed');
  final body = await _json(response);
  return {
    'userId': body['userId'] as String,
    'token': body['accessToken'] as String,
  };
}

Map<String, Object?> _upsertOp({
  required String opId,
  required String recordId,
  Map<String, Object?>? fields,
  int? baseRev,
  String type = 'todo',
}) => {
  'opId': opId,
  'op': 'upsert',
  'recordId': recordId,
  'type': type,
  'fields': fields,
  'baseRev': baseRev,
};

Map<String, Object?> _deleteOp({
  required String opId,
  required String recordId,
  String type = 'todo',
  Map<String, Object?>? fields,
}) => {
  'opId': opId,
  'op': 'delete',
  'recordId': recordId,
  'type': type,
  'fields': fields,
};

Future<Map<String, dynamic>> _push(
  AppServer app,
  String token, {
  required List<Map<String, Object?>> ops,
  int? cursor,
  String deviceId = 'device-1',
  List<String> capabilities = const [],
}) async {
  final response = await _request(
    app.handler,
    'POST',
    '/sync/push',
    token: token,
    body: {
      'deviceId': deviceId,
      'ops': ops,
      'capabilities': capabilities,
      if (cursor != null) 'cursor': cursor,
    },
  );
  final text = await response.readAsString();
  expect(response.statusCode, 200, reason: text);
  return jsonDecode(text) as Map<String, dynamic>;
}

Future<Map<String, dynamic>> _pull(
  AppServer app,
  String token, {
  int? cursor,
  int? limit,
  List<String> capabilities = const [],
}) async {
  final query = <String, String>{
    if (cursor != null) 'cursor': '$cursor',
    if (limit != null) 'limit': '$limit',
    if (capabilities.isNotEmpty) 'capabilities': capabilities.join(','),
  };
  final path = query.isEmpty
      ? '/sync/pull'
      : '/sync/pull?${query.entries.map((e) => '${e.key}=${e.value}').join('&')}';
  final response = await _request(app.handler, 'GET', path, token: token);
  final text = await response.readAsString();
  expect(response.statusCode, 200, reason: text);
  return jsonDecode(text) as Map<String, dynamic>;
}

List<dynamic> _results(Map<String, dynamic> push) =>
    push['results'] as List<dynamic>;

Future<void> _awaitNextSecond(DateTime after) async {
  final target = after.toUtc().add(const Duration(seconds: 1));
  while (DateTime.now().toUtc().isBefore(target)) {
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

String _errorCode(Map<String, dynamic> body) {
  final error = body['error'] as Map<String, dynamic>;
  return error['code'] as String;
}

void main() {
  late AppServer app;

  setUp(() {
    app = AppServer(
      const Config(dbPath: ':memory:', port: 0, jwtSecret: 'test-secret'),
    );
  });

  tearDown(() async {
    await app.close();
  });

  test('capability discovery and pull filter advance by raw seq', () async {
    final account = await _register(app, 'alloc-cursor@example.com');
    final token = account['token']!;
    final discovery = await _request(
      app.handler,
      'GET',
      '/sync/capabilities',
      token: token,
    );
    expect(discovery.statusCode, 200);
    expect((await _json(discovery))['capabilities'], [
      'task_allocation_v1',
      'todo_recurrence_v1',
      'task_instance_state_v1',
      'reminder_tag_attachment_v1',
      'calendar_v1',
    ]);

    final unsupportedPush = await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'allocation-without-capability',
          recordId: 'allocation-without-capability',
          type: 'task_allocation',
          fields: {
            'todoSyncId': 'some-todo',
            'occurrenceId': null,
            'startAt': '2030-01-01T10:00:00.000Z',
            'endAt': '2030-01-01T11:00:00.000Z',
            'state': 'active',
            'createdAt': '2029-01-01T00:00:00.000Z',
            'updatedAt': '2029-01-01T00:00:00.000Z',
          },
        ),
      ],
    );
    expect(
      (_results(unsupportedPush).single as Map<String, dynamic>)['status'],
      'rejected',
    );
    expect(await app.db.select(app.db.records).get(), isEmpty);

    final recurrenceFields = {
      'summary': 'Series',
      'rrule': 'FREQ=DAILY;COUNT=2',
      'recurrenceSpec': {
        'anchor': {
          'source': 'start',
          'valueType': 'dateTime',
          'value': '2026-10-05T09:00:00',
        },
        'timeZone': 'Asia/Shanghai',
        'rrule': 'FREQ=DAILY;COUNT=2',
      },
      'recurrenceRevision': 1,
      'recurrenceLegacyState': 'knownZoned',
    };
    final recurrenceWithoutCapability = await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'recurrence-without-capability',
          recordId: 'recurrence-capability',
          fields: recurrenceFields,
        ),
      ],
    );
    expect(
      (_results(recurrenceWithoutCapability).single as Map)['status'],
      'rejected',
    );
    final recurrenceWithCapability = await _push(
      app,
      token,
      capabilities: ['todo_recurrence_v1'],
      ops: [
        _upsertOp(
          opId: 'recurrence-with-capability',
          recordId: 'recurrence-capability',
          fields: recurrenceFields,
        ),
      ],
    );
    expect(
      (_results(recurrenceWithCapability).single as Map)['status'],
      'applied',
    );

    await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'todo-cursor',
          recordId: 'todo-cursor',
          fields: {'title': 'T'},
        ),
      ],
    );
    await _push(
      app,
      token,
      capabilities: ['task_allocation_v1'],
      ops: [
        _upsertOp(
          opId: 'allocation-cursor',
          recordId: 'allocation-cursor',
          type: 'task_allocation',
          fields: {
            'todoSyncId': 'todo-cursor',
            'occurrenceId': null,
            'startAt': '2030-01-01T10:00:00.000Z',
            'endAt': '2030-01-01T11:00:00.000Z',
            'state': 'active',
            'createdAt': '2029-01-01T00:00:00.000Z',
            'updatedAt': '2029-01-01T00:00:00.000Z',
          },
        ),
      ],
    );
    await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'event-cursor',
          recordId: 'event-cursor',
          type: 'event',
          fields: {'title': 'E'},
        ),
      ],
    );

    final first = await _pull(app, token, cursor: 1, limit: 1);
    expect(first['nextCursor'], 2);
    final hiddenAllocation = await _pull(app, token, cursor: 2, limit: 1);
    expect(hiddenAllocation['changes'], isEmpty);
    expect(hiddenAllocation['nextCursor'], 3);
    final followingVisible = await _pull(app, token, cursor: 3, limit: 1);
    expect((followingVisible['changes'] as List).single['type'], 'event');

    final capable = await _pull(
      app,
      token,
      cursor: 2,
      limit: 1,
      capabilities: ['task_allocation_v1'],
    );
    expect((capable['changes'] as List).single['type'], 'task_allocation');
  });

  test(
    'reminder / tag / attachment rows stay hidden until the capability is declared',
    () async {
      final account = await _register(app, 'structured-records@example.com');
      final token = account['token']!;
      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'tag-op',
            recordId: 'tag-1',
            type: 'tag',
            fields: {'name': 'work', 'color': '#6B7280'},
          ),
          _upsertOp(
            opId: 'reminder-op',
            recordId: 'reminder-1',
            type: 'reminder',
            fields: {
              'parentType': 'event',
              'parentSyncId': 'event-1',
              'triggerTime': '2030-01-01T00:00:00.000Z',
            },
          ),
          _upsertOp(
            opId: 'attachment-op',
            recordId: 'attachment-1',
            type: 'attachment',
            fields: {
              'parentType': 'event',
              'parentSyncId': 'event-1',
              'fileName': 'note.pdf',
              'fileSize': 12,
              'serverFileRef': 'blob-1',
            },
          ),
          _upsertOp(
            opId: 'association-op',
            recordId: 'association-1',
            type: 'tag_association',
            fields: {'parentType': 'event', 'parentSyncId': 'event-1'},
          ),
          _upsertOp(
            opId: 'event-op',
            recordId: 'event-1',
            type: 'event',
            fields: {'title': 'E'},
          ),
        ],
      );

      final legacy = await _pull(app, token, cursor: 0, limit: 10);
      expect(
        [for (final change in legacy['changes'] as List) change['type']],
        ['event'],
        reason: 'an old client would fail the whole pull on an unknown type',
      );
      expect(
        legacy['nextCursor'],
        5,
        reason: 'filtered rows must still advance the raw-seq watermark',
      );

      final capable = await _pull(
        app,
        token,
        cursor: 0,
        limit: 10,
        capabilities: ['reminder_tag_attachment_v1'],
      );
      expect(
        {for (final change in capable['changes'] as List) change['type']},
        {'tag', 'reminder', 'attachment', 'tag_association', 'event'},
      );
    },
  );

  test(
    'calendar records reach only clients that declare calendar_v1',
    () async {
      final account = await _register(app, 'calendars@example.com');
      final token = account['token']!;
      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'calendar-op',
            recordId: 'calendar-1',
            type: 'calendar',
            fields: {'name': 'Work', 'color': '#16A34A', 'isDefault': true},
          ),
          _upsertOp(
            opId: 'calendar-event-op',
            recordId: 'calendar-event-1',
            type: 'event',
            fields: {'title': 'Standup'},
          ),
        ],
      );

      final legacy = await _pull(app, token, cursor: 0, limit: 10);
      expect(
        [for (final change in legacy['changes'] as List) change['type']],
        ['event'],
        reason: 'a pre-calendar client would fail the pull on an unknown type',
      );

      final capable = await _pull(
        app,
        token,
        cursor: 0,
        limit: 10,
        capabilities: ['calendar_v1'],
      );
      final changes = capable['changes'] as List;
      expect(
        {for (final change in changes) change['type']},
        {'calendar', 'event'},
      );
      final calendar = changes.firstWhere(
        (change) => change['type'] == 'calendar',
      );
      expect(calendar['payload']['name'], 'Work');
      expect(calendar['payload']['isDefault'], isTrue);
    },
  );

  test(
    'completion invalidates only future active allocations; hard delete tombstones them',
    () async {
      final account = await _register(app, 'alloc-lifecycle@example.com');
      final token = account['token']!;
      final capabilities = ['task_allocation_v1'];
      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'todo-life-create',
            recordId: 'todo-life',
            fields: {'title': 'T', 'status': 'ACTIVE'},
          ),
        ],
      );
      Map<String, Object?> allocationOp(
        String id,
        String start,
        String state,
      ) => _upsertOp(
        opId: 'create-$id',
        recordId: id,
        type: 'task_allocation',
        fields: {
          'todoSyncId': 'todo-life',
          'occurrenceId': null,
          'startAt': start,
          'endAt': '2030-01-01T12:00:00.000Z',
          'state': state,
          'createdAt': '2029-01-01T00:00:00.000Z',
          'updatedAt': '2029-01-01T00:00:00.000Z',
        },
      );
      await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          allocationOp('future-active', '2030-01-01T10:00:00.000Z', 'active'),
          allocationOp('already-ended', '2029-01-01T10:00:00.000Z', 'active'),
          allocationOp(
            'user-cancelled',
            '2030-01-01T10:00:00.000Z',
            'cancelledByUser',
          ),
        ],
      );
      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'todo-life-complete',
            recordId: 'todo-life',
            fields: {
              'status': 'COMPLETED',
              'completedAt': '2030-01-01T09:00:00.000Z',
            },
            baseRev: 1,
          ),
        ],
      );
      await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          _upsertOp(
            opId: 'move-after-complete',
            recordId: 'future-active',
            type: 'task_allocation',
            fields: {
              'startAt': '2030-01-02T10:00:00.000Z',
              'endAt': '2030-01-02T12:00:00.000Z',
              'updatedAt': '2030-01-01T00:00:00.000Z',
            },
            baseRev: 1,
          ),
          _upsertOp(
            opId: 'reschedule-cancelled',
            recordId: 'user-cancelled',
            type: 'task_allocation',
            fields: {
              'startAt': '2030-01-03T10:00:00.000Z',
              'endAt': '2030-01-03T12:00:00.000Z',
              'updatedAt': '2030-01-01T00:00:00.000Z',
            },
            baseRev: 1,
          ),
        ],
      );
      var changes =
          (await _pull(app, token, capabilities: capabilities))['changes']
              as List;
      final byId = {for (final row in changes) row['id']: row};
      expect(
        byId['future-active']['payload']['state'],
        'invalidatedByCompletion',
      );
      expect(byId['already-ended']['payload']['state'], 'active');
      expect(byId['user-cancelled']['payload']['state'], 'cancelledByUser');
      expect(
        byId['future-active']['payload']['startAt'],
        '2030-01-02T10:00:00.000Z',
      );
      expect(
        byId['user-cancelled']['payload']['startAt'],
        '2030-01-03T10:00:00.000Z',
      );

      await _push(
        app,
        token,
        ops: [
          _deleteOp(
            opId: 'hard-delete-life',
            recordId: 'todo-life',
            fields: {'hardDelete': true},
          ),
        ],
        capabilities: capabilities,
      );
      final lateEdit = await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          _upsertOp(
            opId: 'late-allocation-edit',
            recordId: 'future-active',
            type: 'task_allocation',
            fields: {
              'startAt': '2031-01-01T10:00:00.000Z',
              'endAt': '2031-01-01T12:00:00.000Z',
            },
            baseRev: 2,
          ),
        ],
      );
      expect(
        (_results(lateEdit).single as Map<String, dynamic>)['status'],
        'conflict',
      );
      changes =
          (await _pull(
                app,
                token,
                cursor: 0,
                capabilities: capabilities,
              ))['changes']
              as List;
      final allocationChanges = changes.where(
        (row) => row['type'] == 'task_allocation',
      );
      expect(allocationChanges, hasLength(3));
      expect(allocationChanges.every((row) => row['deleted'] == true), isTrue);
    },
  );

  test('hard deleting a Todo tombstones only its instance states', () async {
    final account = await _register(app, 'instance-hard-delete@example.com');
    final token = account['token']!;
    final caps = ['task_instance_state_v1'];
    Map<String, Object?> recurringTodo(String id, String opId) => _upsertOp(
      opId: opId,
      recordId: id,
      fields: {
        'summary': id,
        'status': 'NEEDS-ACTION',
        'rrule': 'FREQ=DAILY;COUNT=2',
        'recurrenceSpec': {
          'anchor': {
            'source': 'start',
            'valueType': 'dateTime',
            'value': '2035-05-01T09:00:00',
          },
          'timeZone': 'Asia/Shanghai',
          'rrule': 'FREQ=DAILY;COUNT=2',
        },
        'recurrenceRevision': 1,
        'recurrenceLegacyState': 'knownZoned',
      },
    );
    final firstOccurrence = OccurrenceId.forNominal(
      LocalDateTime(2035, 5, 1, 9, 0, 0),
      'Asia/Shanghai',
    ).value;
    final secondOccurrence = OccurrenceId.forNominal(
      LocalDateTime(2035, 5, 2, 9, 0, 0),
      'Asia/Shanghai',
    ).value;
    final unrelatedOccurrence = OccurrenceId.forNominal(
      LocalDateTime(2035, 5, 1, 10, 0, 0),
      'Asia/Shanghai',
    ).value;
    Map<String, Object?> stateOp(
      String opId,
      String todoId,
      String occurrenceId,
    ) {
      final state = TaskInstanceStatePayload(
        todoSyncId: todoId,
        occurrenceId: occurrenceId,
        status: 'completed',
        completedAt: DateTime.utc(2035, 5, 1, 2),
        updatedAt: DateTime.utc(2035, 5, 1, 2),
      );
      return _upsertOp(
        opId: opId,
        recordId: taskInstanceStateRecordId(todoId, occurrenceId),
        type: 'task_instance_state',
        fields: state.toJson(),
      );
    }

    await _push(
      app,
      token,
      ops: [
        recurringTodo('series-hard-delete', 'create-series-hard-delete'),
        recurringTodo('series-unrelated', 'create-series-unrelated'),
      ],
    );
    await _push(
      app,
      token,
      capabilities: caps,
      ops: [
        stateOp('state-a1', 'series-hard-delete', firstOccurrence),
        stateOp('state-a2', 'series-hard-delete', secondOccurrence),
        stateOp('state-other', 'series-unrelated', unrelatedOccurrence),
      ],
    );

    final before = await _pull(app, token, cursor: 0, capabilities: caps);
    final beforeRows = (before['changes'] as List)
        .where((row) => row['type'] == 'task_instance_state')
        .toList();
    expect(beforeRows, hasLength(3));
    final delete = await _push(
      app,
      token,
      capabilities: caps,
      ops: [
        _deleteOp(
          opId: 'hard-delete-series',
          recordId: 'series-hard-delete',
          fields: {'hardDelete': true},
        ),
      ],
    );
    expect((_results(delete).single as Map)['status'], 'applied');

    final after = await _pull(app, token, cursor: 0, capabilities: caps);
    final states = (after['changes'] as List)
        .where((row) => row['type'] == 'task_instance_state')
        .toList();
    expect(states, hasLength(3));
    final byOccurrence = {
      for (final row in states) row['payload']['occurrenceId']: row,
    };
    expect(byOccurrence[firstOccurrence]['deleted'], isTrue);
    expect(byOccurrence[secondOccurrence]['deleted'], isTrue);
    expect(byOccurrence[unrelatedOccurrence]['deleted'], isFalse);

    final lateState = await _push(
      app,
      token,
      capabilities: caps,
      ops: [
        stateOp(
          'late-state-resurrection',
          'series-hard-delete',
          firstOccurrence,
        ),
      ],
    );
    expect((_results(lateState).single as Map)['status'], 'rejected');
    final finalPull = await _pull(app, token, cursor: 0, capabilities: caps);
    final finalStates = (finalPull['changes'] as List)
        .where((row) => row['type'] == 'task_instance_state')
        .toList();
    expect(finalStates.where((row) => row['deleted'] == false), hasLength(1));
  });

  test(
    'push replay with same opId returns stored result verbatim, no state change',
    () async {
      final account = await _register(app, 'idem@example.com');
      final token = account['token']!;
      final userId = account['userId']!;
      final seqCalls = <(String, int)>[];
      app.onSeqAdvanced = (id, seq) => seqCalls.add((id, seq));

      final op = _upsertOp(
        opId: 'op-idem-1',
        recordId: 'rec-1',
        fields: {'title': 'hello'},
      );
      final first = await _push(app, token, ops: [op]);
      final firstResult = _results(first).single as Map<String, dynamic>;
      expect(firstResult['status'], 'applied');
      expect(first['cursor'], 1);
      expect(seqCalls, [(userId, 1)]);

      final second = await _push(app, token, ops: [op]);
      final secondResult = _results(second).single as Map<String, dynamic>;
      // Original stored status is replayed as-is; the client retry sees the
      // exact same answer it got the first time.
      expect(secondResult['status'], 'applied');
      expect(secondResult, firstResult);
      expect(second['cursor'], 1);

      final pull = await _pull(app, token, cursor: 0);
      final changes = pull['changes'] as List<dynamic>;
      expect(changes, hasLength(1));
      final record = changes.single as Map<String, dynamic>;
      expect(record['rev'], 1);
      expect(record['payload'], {'title': 'hello'});

      // No mutation happened on replay, so the SSE seam must not fire again.
      expect(seqCalls, [(userId, 1)]);
      final storedOps = await app.db.select(app.db.syncOps).get();
      expect(storedOps, hasLength(1));
    },
  );

  test(
    'stale baseRev upsert merges fields: set fields win, unset fields kept',
    () async {
      final token = (await _register(app, 'merge@example.com'))['token']!;

      final create = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-m-create',
            recordId: 'rec-m',
            fields: {'title': 'base title', 'start': 'base start'},
          ),
        ],
      );
      expect(_results(create).single['status'], 'applied');

      // Device A bumps rev to 2 with a title change.
      final deviceA = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-m-a',
            recordId: 'rec-m',
            fields: {'title': 'from A'},
            baseRev: 1,
          ),
        ],
      );
      final aResult = _results(deviceA).single as Map<String, dynamic>;
      expect(aResult['status'], 'applied');
      expect((aResult['serverRecord'] as Map<String, dynamic>)['rev'], 2);

      // Device B still holds baseRev 1 and only touches start — stale baseRev
      // must not clobber A's title (field-level LWW, arrival order wins).
      final deviceB = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-m-b',
            recordId: 'rec-m',
            fields: {'start': 'from B'},
            baseRev: 1,
          ),
        ],
      );
      final bResult = _results(deviceB).single as Map<String, dynamic>;
      expect(bResult['status'], 'applied');
      final merged = bResult['serverRecord'] as Map<String, dynamic>;
      expect(merged['rev'], 3);
      expect(merged['payload'], {'title': 'from A', 'start': 'from B'});

      final pull = await _pull(app, token, cursor: 0);
      final changes = pull['changes'] as List<dynamic>;
      expect(changes, hasLength(1));
      expect((changes.single as Map<String, dynamic>)['payload'], {
        'title': 'from A',
        'start': 'from B',
      });
    },
  );

  test(
    'delete vs update: delete wins by arrival, later upsert resurrects tombstone',
    () async {
      final token = (await _register(app, 'race@example.com'))['token']!;

      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-r-create',
            recordId: 'rec-r',
            fields: {'title': 't0', 'start': 's0'},
          ),
        ],
      );
      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-r-update',
            recordId: 'rec-r',
            fields: {'title': 't1'},
            baseRev: 1,
          ),
        ],
      );

      final deleted = await _push(
        app,
        token,
        ops: [_deleteOp(opId: 'op-r-delete', recordId: 'rec-r')],
      );
      final deleteResult = _results(deleted).single as Map<String, dynamic>;
      expect(deleteResult['status'], 'applied');
      final tombstone = deleteResult['serverRecord'] as Map<String, dynamic>;
      expect(tombstone['deleted'], true);
      expect(tombstone['rev'], 3);

      // Arrival order rule: an update whose server receive time falls in a
      // later second than the tombstone applies (server clock only).
      await _awaitNextSecond(DateTime.parse(tombstone['serverTs'] as String));
      final resurrect = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-r-resurrect',
            recordId: 'rec-r',
            fields: {'title': 't2', 'start': 's1'},
            baseRev: 2,
          ),
        ],
      );
      final resurrectResult =
          _results(resurrect).single as Map<String, dynamic>;
      expect(resurrectResult['status'], 'applied');
      final revived = resurrectResult['serverRecord'] as Map<String, dynamic>;
      expect(revived['deleted'], false);
      expect(revived['rev'], 4);
      expect(revived['payload'], {'title': 't2', 'start': 's1'});

      final pull = await _pull(app, token, cursor: 0);
      final changes = pull['changes'] as List<dynamic>;
      expect(changes, hasLength(1));
      expect((changes.single as Map<String, dynamic>)['deleted'], false);
    },
  );

  test(
    'partial failure: middle op rejected, neighbors applied and persisted',
    () async {
      final account = await _register(app, 'partial@example.com');
      final token = account['token']!;
      final seqCalls = <(String, int)>[];
      app.onSeqAdvanced = (id, seq) => seqCalls.add((id, seq));

      final ops = [
        _upsertOp(opId: 'op-p-1', recordId: 'rec-p1', fields: {'title': 'one'}),
        // Invalid: upsert carries no fields to apply.
        _upsertOp(opId: 'op-p-2', recordId: 'rec-p2', fields: null),
        _upsertOp(
          opId: 'op-p-3',
          recordId: 'rec-p3',
          fields: {'title': 'three'},
        ),
      ];
      final push = await _push(app, token, ops: ops);
      final results = _results(push);
      expect(results, hasLength(3));
      expect(results[0]['opId'], 'op-p-1');
      expect(results[0]['status'], 'applied');
      expect(results[1]['opId'], 'op-p-2');
      expect(results[1]['status'], 'rejected');
      expect(results[1]['code'], errValidation);
      expect(results[2]['opId'], 'op-p-3');
      expect(results[2]['status'], 'applied');
      expect(push['cursor'], 2);

      final pull = await _pull(app, token, cursor: 0);
      final changes = pull['changes'] as List<dynamic>;
      expect(changes, hasLength(2));
      final ids = changes.map((c) => (c as Map<String, dynamic>)['id']).toSet();
      expect(ids, {'rec-p1', 'rec-p3'});

      // Replaying the whole batch keeps every stored verdict and mutates nothing.
      final seqCallsAfterFirst = [...seqCalls];
      final replay = await _push(app, token, ops: ops, cursor: 2);
      final replayResults = _results(replay);
      expect(replayResults[0]['status'], 'applied');
      expect(replayResults[1]['status'], 'rejected');
      expect(replayResults[2]['status'], 'applied');
      expect(replay['cursor'], 2);
      expect(seqCalls, seqCallsAfterFirst);
    },
  );

  test(
    'push piggyback carries other-device changes and reports current cursor',
    () async {
      final token = (await _register(app, 'piggy@example.com'))['token']!;

      final first = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-pig-1',
            recordId: 'rec-pig-1',
            fields: {'title': '1'},
          ),
        ],
      );
      expect(first['cursor'], 1);

      // Another device writes while device-1 still holds cursor 1.
      await _push(
        app,
        token,
        deviceId: 'device-2',
        ops: [
          _upsertOp(
            opId: 'op-pig-2',
            recordId: 'rec-pig-2',
            fields: {'title': '2'},
          ),
        ],
      );

      final push = await _push(
        app,
        token,
        cursor: 1,
        ops: [
          _upsertOp(
            opId: 'op-pig-3',
            recordId: 'rec-pig-3',
            fields: {'title': '3'},
          ),
        ],
      );
      final piggyback = push['piggyback'] as List<dynamic>;
      final piggyIds = piggyback
          .map((r) => (r as Map<String, dynamic>)['id'] as String)
          .toSet();
      expect(piggyIds, {'rec-pig-2', 'rec-pig-3'});
      expect(push['cursor'], 3);

      // Piggyback is capped at 100 changes; cursor is the watermark of what
      // THIS response delivered (seq 100), never the head — adopting the head
      // here would silently skip seqs 101-104.
      final bulk = List.generate(
        100,
        (i) => _upsertOp(
          opId: 'op-bulk-$i',
          recordId: 'rec-bulk-$i',
          fields: {'title': 'b$i'},
        ),
      );
      await _push(app, token, ops: bulk);
      final capped = await _push(
        app,
        token,
        cursor: 0,
        ops: [
          _upsertOp(
            opId: 'op-tail',
            recordId: 'rec-tail',
            fields: {'title': 'x'},
          ),
        ],
      );
      expect((capped['piggyback'] as List<dynamic>), hasLength(100));
      expect(capped['cursor'], 100);

      // Lossless continuation: resuming from the delivered watermark brings
      // exactly the undelivered tail (seqs 101-104).
      final tail = await _pull(app, token, cursor: capped['cursor'] as int);
      final tailChanges = tail['changes'] as List<dynamic>;
      expect(tailChanges, hasLength(4));
      expect(
        tailChanges.map((c) => (c as Map<String, dynamic>)['id']).toSet(),
        {'rec-bulk-97', 'rec-bulk-98', 'rec-bulk-99', 'rec-tail'},
      );
      expect(tail['hasMore'], isFalse);
    },
  );

  test(
    'push cursor edge: empty piggyback keeps request cursor or returns head',
    () async {
      final token = (await _register(app, 'watermark@example.com'))['token']!;

      // Empty + omitted: fresh account, head is 0.
      final fresh = await _push(app, token, ops: []);
      expect(fresh['piggyback'], isEmpty);
      expect(fresh['cursor'], 0);

      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-wm-1',
            recordId: 'rec-wm-1',
            fields: {'title': '1'},
          ),
        ],
      );

      // Empty + provided: no changes above the (ahead) request cursor — the
      // watermark stays where the client put it, never rewinds to head.
      final ahead = await _push(app, token, ops: [], cursor: 99);
      expect(ahead['piggyback'], isEmpty);
      expect(ahead['cursor'], 99);
    },
  );

  test('pull paginates with hasMore and advances cursor', () async {
    final token = (await _register(app, 'page@example.com'))['token']!;

    final ops = List.generate(
      5,
      (i) => _upsertOp(
        opId: 'op-page-$i',
        recordId: 'rec-page-$i',
        fields: {'title': 'p$i'},
      ),
    );
    await _push(app, token, ops: ops);

    final seen = <String>[];
    var cursor = 0;
    var pages = 0;
    while (true) {
      final page = await _pull(app, token, cursor: cursor, limit: 2);
      final changes = page['changes'] as List<dynamic>;
      final hasMore = page['hasMore'] as bool;
      expect(page['nextCursor'], isA<int>());
      if (changes.isEmpty) {
        expect(hasMore, isFalse);
        break;
      }
      final seqs = changes.map(
        (c) => (c as Map<String, dynamic>)['id'] as String,
      );
      seen.addAll(seqs);
      cursor = page['nextCursor'] as int;
      pages++;
      if (!hasMore) {
        break;
      }
      expect(pages, lessThan(10), reason: 'pagination must terminate');
    }
    expect(pages, 3);
    expect(seen, hasLength(5));
    expect(seen.toSet(), hasLength(5));

    final empty = await _pull(app, token, cursor: cursor, limit: 2);
    expect(empty['changes'], isEmpty);
    expect(empty['hasMore'], isFalse);
    expect(empty['nextCursor'], cursor);

    final bad = await _request(
      app.handler,
      'GET',
      '/sync/pull?cursor=0&limit=abc',
      token: token,
    );
    expect(bad.statusCode, 400);
    expect(_errorCode(await _json(bad)), errValidation);
  });

  test('tombstone propagates through pull', () async {
    final token = (await _register(app, 'tomb@example.com'))['token']!;

    await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'op-t-create',
          recordId: 'rec-t',
          fields: {'title': 'keep me'},
        ),
      ],
    );
    final before = await _pull(app, token, cursor: 0);
    final live =
        (before['changes'] as List<dynamic>).single as Map<String, dynamic>;
    expect(live['deleted'], false);
    expect(live['rev'], 1);
    final cursorBeforeDelete = before['nextCursor'] as int;

    await _push(
      app,
      token,
      ops: [_deleteOp(opId: 'op-t-delete', recordId: 'rec-t')],
    );

    final after = await _pull(app, token, cursor: cursorBeforeDelete);
    final changes = after['changes'] as List<dynamic>;
    expect(changes, hasLength(1));
    final tombstone = changes.single as Map<String, dynamic>;
    expect(tombstone['deleted'], true);
    expect(tombstone['rev'], 2);
    expect(tombstone['payload'], {'title': 'keep me'});
    expect(after['hasMore'], isFalse);
  });

  test(
    'same-second tie-break: lower incoming opId loses to tombstone',
    () async {
      final token = (await _register(app, 'tie@example.com'))['token']!;

      // The second boundary can fall between the delete write and the upsert
      // receive; retry with fresh records until both land in the same second.
      // Crossing chance per attempt is ~1% of a 10ms gap, so 8 attempts is
      // effectively certain to pin the tie-break branch at least once.
      var pinned = false;
      for (var attempt = 0; attempt < 8 && !pinned; attempt++) {
        final recordId = 'rec-tie-$attempt';
        await _push(
          app,
          token,
          ops: [
            _upsertOp(
              opId: 'op-tie-create-$attempt',
              recordId: recordId,
              fields: {'title': 'tie'},
            ),
          ],
        );
        final deleted = await _push(
          app,
          token,
          ops: [
            _deleteOp(opId: 'zzzzzzzzzzzzzzzzzz-$attempt', recordId: recordId),
          ],
        );
        final tombstone =
            _results(deleted).single['serverRecord'] as Map<String, dynamic>;
        expect(tombstone['deleted'], true);

        final upserted = await _push(
          app,
          token,
          ops: [
            _upsertOp(
              opId: 'aaaaaaaaaaaaaaaaaa-$attempt',
              recordId: recordId,
              fields: {'title': 'late'},
              baseRev: 2,
            ),
          ],
        );
        final result = _results(upserted).single as Map<String, dynamic>;
        if (result['status'] == 'conflict') {
          final returned = result['serverRecord'] as Map<String, dynamic>;
          expect(returned['deleted'], true);
          expect(returned['rev'], tombstone['rev']);
          expect(result['code'], errConflict);
          pinned = true;
        } else {
          // Applied only means the upsert landed in a later second.
          expect(result['status'], 'applied');
        }
      }
      expect(
        pinned,
        isTrue,
        reason: 'never landed delete+upsert in the same second',
      );

      final pull = await _pull(app, token, cursor: 0);
      final stillDeleted = (pull['changes'] as List<dynamic>).where(
        (c) => (c as Map<String, dynamic>)['deleted'] == true,
      );
      expect(stillDeleted, isNotEmpty);
    },
  );

  group('lww decideTombstoneVsUpsert', () {
    final sameSecond = DateTime.utc(2026, 9, 23, 10, 0, 0);

    test('same second: higher incoming opId wins', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'op-del',
          incomingOpId: 'op-upsert',
        ),
        TombstoneUpsertDecision.apply,
      );
    });

    test('same second: lower incoming opId loses', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'op-upsert',
          incomingOpId: 'op-del',
        ),
        TombstoneUpsertDecision.conflict,
      );
    });

    test('same second: equal opId keeps the tombstone', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond,
          recordLastOpId: 'same',
          incomingOpId: 'same',
        ),
        TombstoneUpsertDecision.conflict,
      );
    });

    test('tombstone in a later second than the op always conflicts', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond.subtract(const Duration(seconds: 1)),
          recordLastOpId: 'a',
          incomingOpId: 'z',
        ),
        TombstoneUpsertDecision.conflict,
      );
    });

    test('tombstone in an earlier second than the op always applies', () {
      expect(
        decideTombstoneVsUpsert(
          recordServerTs: sameSecond,
          opTs: sameSecond.add(const Duration(seconds: 1)),
          recordLastOpId: 'z',
          incomingOpId: 'a',
        ),
        TombstoneUpsertDecision.apply,
      );
    });
  });

  test('upsert for unknown record with positive baseRev is rejected', () async {
    final token = (await _register(app, 'unknown@example.com'))['token']!;

    final push = await _push(
      app,
      token,
      ops: [
        _upsertOp(
          opId: 'op-ghost',
          recordId: 'rec-ghost',
          fields: {'title': 'ghost'},
          baseRev: 5,
        ),
      ],
    );
    final result = _results(push).single as Map<String, dynamic>;
    expect(result['status'], 'rejected');
    expect(result['code'], errValidation);
    expect(push['cursor'], 0);

    final pull = await _pull(app, token, cursor: 0);
    expect(pull['changes'], isEmpty);
  });

  test(
    'upsert with mismatched type is rejected and record unchanged',
    () async {
      final token = (await _register(app, 'retag@example.com'))['token']!;

      await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-type-create',
            recordId: 'rec-type',
            fields: {'title': 'event title'},
            type: 'event',
          ),
        ],
      );

      final retag = await _push(
        app,
        token,
        ops: [
          _upsertOp(
            opId: 'op-type-retag',
            recordId: 'rec-type',
            fields: {'title': 'sneaky todo'},
            baseRev: 1,
            type: 'todo',
          ),
        ],
      );
      final result = _results(retag).single as Map<String, dynamic>;
      expect(result['status'], 'rejected');
      expect(result['code'], errValidation);
      expect(retag['cursor'], 1);

      final pull = await _pull(app, token, cursor: 0);
      final record =
          (pull['changes'] as List<dynamic>).single as Map<String, dynamic>;
      expect(record['type'], 'event');
      expect(record['payload'], {'title': 'event title'});
      expect(record['rev'], 1);
      expect(record['deleted'], false);
    },
  );

  test('sync routes are auth-gated and reject malformed envelope', () async {
    final anonymousPush = await _request(
      app.handler,
      'POST',
      '/sync/push',
      body: {'deviceId': 'device-1', 'ops': <Object>[]},
    );
    expect(anonymousPush.statusCode, 401);
    expect(_errorCode(await _json(anonymousPush)), errUnauthorized);

    final anonymousPull = await _request(app.handler, 'GET', '/sync/pull');
    expect(anonymousPull.statusCode, 401);
    expect(_errorCode(await _json(anonymousPull)), errUnauthorized);

    final account = await _register(app, 'envelope@example.com');
    final bad = await _request(
      app.handler,
      'POST',
      '/sync/push',
      token: account['token'],
      body: {'ops': <Object>[]},
    );
    expect(bad.statusCode, 400);
    expect(_errorCode(await _json(bad)), errValidation);
  });

  test('/sync/push over the 256KB cap returns the 413 envelope', () async {
    final token = (await _register(app, 'bigbody@example.com'))['token']!;
    final oversized = List.filled(256 * 1024 + 1, 'x').join();
    final response = await _request(
      app.handler,
      'POST',
      '/sync/push',
      token: token,
      rawBody: oversized,
    );
    expect(response.statusCode, 413);
    final body = await _json(response);
    expect(_errorCode(body), errValidation);
    final error = body['error'] as Map<String, dynamic>;
    expect(error['message'], contains('256KB'));
  });

  test(
    'instance completion invalidates only matching occurrence allocations',
    () async {
      final account = await _register(app, 'instance-completion@example.com');
      final token = account['token']!;
      const todoId = 'series-instance-test';
      const firstOccurrence = 'v1:DT:2026-10-05T09:00:00@Asia/Shanghai';
      const secondOccurrence = 'v1:DT:2026-10-06T09:00:00@Asia/Shanghai';
      final todoFields = {
        'summary': 'Series',
        'status': 'NEEDS-ACTION',
        'rrule': 'FREQ=DAILY;COUNT=2',
        'recurrenceSpec': {
          'anchor': {
            'source': 'start',
            'valueType': 'dateTime',
            'value': '2026-10-05T09:00:00',
          },
          'timeZone': 'Asia/Shanghai',
          'rrule': 'FREQ=DAILY;COUNT=2',
        },
        'recurrenceRevision': 1,
        'recurrenceLegacyState': 'knownZoned',
      };
      final capabilities = [
        SyncCapability.todoRecurrenceV1,
        SyncCapability.taskAllocationV1,
        SyncCapability.taskInstanceStateV1,
      ];
      await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          _upsertOp(
            opId: 'instance-series',
            recordId: todoId,
            fields: todoFields,
          ),
          for (final item in [
            ('allocation-a', firstOccurrence, '2026-10-07T09:00:00.000Z'),
            ('allocation-b', secondOccurrence, '2026-10-08T09:00:00.000Z'),
          ])
            _upsertOp(
              opId: item.$1,
              recordId: item.$1,
              type: 'task_allocation',
              fields: {
                'todoSyncId': todoId,
                'occurrenceId': item.$2,
                'startAt': item.$3,
                'endAt': item.$3.replaceFirst('09:00', '10:00'),
                'state': 'active',
                'createdAt': '2026-10-01T00:00:00.000Z',
                'updatedAt': '2026-10-01T00:00:00.000Z',
              },
            ),
        ],
      );
      final completedAt = DateTime.utc(2026, 10, 6, 12);
      final state = TaskInstanceStatePayload(
        todoSyncId: todoId,
        occurrenceId: firstOccurrence,
        status: 'completed',
        completedAt: completedAt,
        updatedAt: completedAt,
      );
      await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          _upsertOp(
            opId: 'complete-first-instance',
            recordId: taskInstanceStateRecordId(todoId, firstOccurrence),
            type: 'task_instance_state',
            fields: state.toJson(),
          ),
        ],
      );
      final allocations = await (app.db.select(
        app.db.records,
      )..where((row) => row.type.equals('task_allocation'))).get();
      final states = {
        for (final row in allocations)
          row.id:
              (jsonDecode(row.payloadJson) as Map<String, dynamic>)['state'],
      };
      expect(states['allocation-a'], 'invalidatedByCompletion');
      expect(states['allocation-b'], 'active');
      final todoRow = await (app.db.select(
        app.db.records,
      )..where((row) => row.id.equals(todoId))).getSingle();
      final todo = jsonDecode(todoRow.payloadJson) as Map<String, dynamic>;
      expect(todo['status'], 'NEEDS-ACTION');

      final staleReopen = TaskInstanceStatePayload(
        todoSyncId: todoId,
        occurrenceId: firstOccurrence,
        status: 'pending',
        completedAt: null,
        updatedAt: DateTime.utc(2026, 10, 5, 12),
      );
      await _push(
        app,
        token,
        capabilities: capabilities,
        ops: [
          _upsertOp(
            opId: 'a-stale-reopen',
            recordId: taskInstanceStateRecordId(todoId, firstOccurrence),
            type: 'task_instance_state',
            fields: staleReopen.toJson(),
            baseRev: 1,
          ),
        ],
      );
      final stateRow =
          await (app.db.select(app.db.records)..where(
                (row) => row.id.equals(
                  taskInstanceStateRecordId(todoId, firstOccurrence),
                ),
              ))
              .getSingle();
      expect(
        (jsonDecode(stateRow.payloadJson) as Map<String, dynamic>)['status'],
        'completed',
      );
    },
  );
}
