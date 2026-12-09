import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/sync/background_sync.dart';
import 'package:dayspark/domain/sync/foreground_sync_poller.dart';
import 'package:dayspark/domain/sync/sync_api_client.dart';
import 'package:dayspark/domain/sync/sync_config.dart';
import 'package:dayspark/domain/sync/sync_engine.dart';
import 'package:dayspark/domain/sync/sync_outbox.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';

import 'sync_test_support.dart';

Future<void> _waitUntilAsync(
  Future<bool> Function() condition, {
  String? reason,
}) async {
  for (var i = 0; i < 200; i++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail(reason ?? 'condition not met in time');
}

class _FakeScheduler implements BackgroundSyncScheduler {
  final List<bool> calls = [];
  int initializations = 0;

  @override
  Future<void> initialize() async {
    initializations++;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    calls.add(enabled);
  }

  @override
  Future<bool> isRegistered() async => calls.isNotEmpty && calls.last;
}

SyncRecord _remoteEvent({
  required String id,
  required DateTime startDt,
  int rev = 2,
}) => SyncRecord(
  id: id,
  type: RecordType.event,
  payload: <String, Object?>{
    'calendarId': 1,
    'summary': 'remote $id',
    'startDt': startDt.toUtc().toIso8601String(),
    'endDt': startDt.add(const Duration(hours: 1)).toUtc().toIso8601String(),
    'isAllDay': false,
    'description': null,
    'location': null,
    'rrule': null,
    'deletedAt': null,
    'createdAt': '2026-09-01T00:00:00.000Z',
    'updatedAt': '2026-09-22T00:00:00.000Z',
  },
  rev: rev,
  deleted: false,
  serverTs: DateTime.utc(2026, 9, 23, 8),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File dbFile;
  late FakeSyncApiClient api;
  late MemoryTokenStore tokens;
  var apiFactories = 0;
  var databasesOpened = 0;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('dayspark_bg_sync_');
    dbFile = File('${tempDir.path}/sync.db');
    api = FakeSyncApiClient();
    tokens = MemoryTokenStore(access: 'access-1', refresh: 'refresh-1');
    apiFactories = 0;
    databasesOpened = 0;
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  /// Seeds the prefs of an already-synced, logged-in account. Capability
  /// flags are set so the engine starts a normal round instead of the
  /// first-configure backfill from cursor 0.
  void seedConfiguredPrefs({int cursor = 4, bool enabled = true}) {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'sync_base_url': 'https://sync.example',
      'sync_pull_cursor': cursor,
      'feature_sync': enabled,
      'last_sync_identity': 'https://sync.example|user-1',
      'sync_task_allocation_capability_enabled': true,
      'sync_todo_recurrence_capability_enabled': true,
      'sync_task_instance_state_capability_enabled': true,
      'sync_reminder_tag_attachment_capability_enabled': true,
      'sync_calendar_entity_enabled': true,
    });
  }

  AppDatabase openDb() {
    databasesOpened++;
    return AppDatabase.forTesting(NativeDatabase(dbFile));
  }

  BackgroundSyncRunner buildRunner() => BackgroundSyncRunner(
    loadPreferences: SharedPreferences.getInstance,
    tokenStore: tokens,
    openDatabase: openDb,
    apiFactory: ({required baseUrl, required deviceId, required tokens}) {
      apiFactories++;
      expect(baseUrl, 'https://sync.example');
      return (api: api, attachments: null);
    },
  );

  group('registration', () {
    test('repeated enable/disable is idempotent', () async {
      final scheduler = _FakeScheduler();
      final registration = BackgroundSyncRegistration(scheduler);

      await registration.setEnabled(true);
      await registration.setEnabled(true);
      await registration.setEnabled(true);
      expect(scheduler.calls, [true], reason: 'one register, no repeats');

      await registration.setEnabled(false);
      await registration.setEnabled(false);
      expect(scheduler.calls, [true, false], reason: 'one cancel, no repeats');
      expect(await registration.isRegistered(), isFalse);
    });

    test('a failed transition is retried on the next reconciliation', () async {
      final scheduler = _FlakyScheduler();
      final registration = BackgroundSyncRegistration(scheduler);

      await expectLater(registration.setEnabled(true), throwsA(isA<StateError>()));
      expect(registration.applied, isNull);

      await registration.setEnabled(true);
      expect(scheduler.calls, [true, true]);
      expect(registration.applied, isTrue);
    });
  });

  group('gating', () {
    test('not configured: no database, no network', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'feature_sync': true,
      });

      final outcome = await buildRunner().run();

      expect(outcome, BackgroundSyncOutcome.skippedNotConfigured);
      expect(apiFactories, 0);
      expect(databasesOpened, 0);
    });

    test('signed out: no database, no network', () async {
      seedConfiguredPrefs();
      tokens = MemoryTokenStore();

      final outcome = await buildRunner().run();

      expect(outcome, BackgroundSyncOutcome.skippedSignedOut);
      expect(apiFactories, 0);
      expect(databasesOpened, 0);
    });

    test('sync disabled: no database, no network', () async {
      seedConfiguredPrefs(enabled: false);

      final outcome = await buildRunner().run();

      expect(outcome, BackgroundSyncOutcome.skippedDisabled);
      expect(apiFactories, 0);
      expect(databasesOpened, 0);
    });
  });

  test('round pushes the outbox and pulls from the stored cursor', () async {
    seedConfiguredPrefs(cursor: 4);
    api.onPull = (cursor) => PullResponse(
      changes: [_remoteEvent(id: 'remote-1', startDt: DateTime(2026, 9, 24, 9))],
      nextCursor: 5,
      hasMore: false,
    );

    // Prepare a local edit that must ride the background round.
    var db = openDb();
    final calendarId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Personal'));
    final eventId = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'edited offline',
            startDt: DateTime(2026, 9, 25, 10),
            endDt: DateTime(2026, 9, 25, 11),
          ),
        );
    await SyncOutbox.enqueueUpsert(db, RecordType.event, eventId);
    await db.close();

    final outcome = await buildRunner().run();

    expect(outcome, BackgroundSyncOutcome.completed);
    expect(api.pushCalls, hasLength(1));
    final push = api.pushCalls.single;
    expect(push.deviceId, isNotEmpty);
    expect(
      push.ops.map((op) => op.type),
      contains(RecordType.event),
      reason: 'the offline edit is in the background push',
    );
    expect(api.pullCalls, [4], reason: 'pull resumes at the stored watermark');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('sync_pull_cursor'), 5);

    db = openDb();
    final pulled = await (db.select(
      db.events,
    )..where((t) => t.syncId.equals('remote-1'))).getSingleOrNull();
    expect(pulled, isNotNull, reason: 'the background pull applied the record');
    await db.close();
  });

  test('network failure reports failed and the next run retries', () async {
    seedConfiguredPrefs(cursor: 4);
    api.pushError = const SyncTransportException(0);

    expect(await buildRunner().run(), BackgroundSyncOutcome.failed);
    expect(api.pushCalls, hasLength(1), reason: 'it did try the network');

    api.pushError = null;
    expect(await buildRunner().run(), BackgroundSyncOutcome.completed);
    expect(api.pushCalls, hasLength(2), reason: 'the retry actually ran');
  });

  test('offline catch-up paginates from the stored cursor', () async {
    seedConfiguredPrefs(cursor: 2);
    api.onPull = (cursor) {
      if (cursor == 2) {
        return PullResponse(
          changes: [
            _remoteEvent(id: 'catch-up-a', startDt: DateTime(2026, 9, 20, 9)),
          ],
          nextCursor: 4,
          hasMore: true,
        );
      }
      return PullResponse(
        changes: [
          _remoteEvent(id: 'catch-up-b', startDt: DateTime(2026, 9, 21, 9)),
        ],
        nextCursor: 8,
        hasMore: false,
      );
    };

    expect(await buildRunner().run(), BackgroundSyncOutcome.completed);

    expect(api.pullCalls, [2, 4], reason: 'never restarts from zero');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('sync_pull_cursor'), 8);

    final db = openDb();
    final ids = await (db.select(
      db.events,
    )..where((t) => t.syncId.isIn(['catch-up-a', 'catch-up-b']))).get();
    expect(ids, hasLength(2), reason: 'both pages landed');
    await db.close();
  });

  test('foreground resume still syncs after the background round', () async {
    seedConfiguredPrefs(cursor: 4);
    api.onPull = (cursor) => PullResponse(
      changes: const [],
      nextCursor: cursor,
      hasMore: false,
    );

    expect(await buildRunner().run(), BackgroundSyncOutcome.completed);

    // A new remote change arrives while the app is closed.
    api.onPull = (cursor) => PullResponse(
      changes: [
        _remoteEvent(id: 'arrived-while-closed', startDt: DateTime(2026, 9, 26)),
      ],
      nextCursor: cursor + 1,
      hasMore: false,
    );

    final prefs = await SharedPreferences.getInstance();
    final db = openDb();
    final engine = SyncEngine(
      db: db,
      api: api,
      cursorStore: PrefsSyncCursorStore(prefs),
      tokenStore: tokens,
      snapshots: PrefsSyncSnapshotStore(prefs),
      deviceId: 'device',
    );
    final poller = ForegroundSyncPoller(requestRound: engine.requestRound);
    try {
      await engine.start();
      poller.resumed();
      await _waitUntilAsync(() async {
        final row = await (db.select(
          db.events,
        )..where((t) => t.syncId.equals('arrived-while-closed'))).getSingleOrNull();
        return row != null;
      }, reason: 'resume must catch the change made while backgrounded');
    } finally {
      poller.dispose();
      await engine.stop();
      await db.close();
    }
  });
}

class _FlakyScheduler implements BackgroundSyncScheduler {
  final List<bool> calls = [];
  bool failOnce = true;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setEnabled(bool enabled) async {
    calls.add(enabled);
    if (failOnce) {
      failOnce = false;
      throw StateError('scheduler unavailable');
    }
  }

  @override
  Future<bool> isRegistered() async => false;
}
