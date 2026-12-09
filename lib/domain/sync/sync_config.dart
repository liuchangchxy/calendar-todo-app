import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class SyncConfig {
  const SyncConfig({required this.baseUrl});

  final String baseUrl;
}

abstract class SyncConfigStore {
  Future<SyncConfig?> load();
  Future<void> save(SyncConfig config);
  Future<void> clear();
}

class PrefsSyncConfigStore implements SyncConfigStore {
  PrefsSyncConfigStore(this._prefs);

  static const _key = 'sync_base_url';

  final SharedPreferences _prefs;

  @override
  Future<SyncConfig?> load() async {
    final url = _prefs.getString(_key);
    if (url == null || url.isEmpty) return null;
    return SyncConfig(baseUrl: url);
  }

  @override
  Future<void> save(SyncConfig config) =>
      _prefs.setString(_key, config.baseUrl);

  @override
  Future<void> clear() => _prefs.remove(_key);
}

/// Pull watermark: everything at or below the stored cursor is already
/// held locally (push.piggyback / pull.nextCursor both honor it).
abstract class SyncCursorStore {
  Future<int?> read();
  Future<void> write(int cursor);

  /// Whether the current server dataset has been fully scanned with
  /// TaskAllocation enabled. Null means this client predates capability-aware
  /// cursor tracking and must perform a compatibility backfill.
  Future<bool?> readTaskAllocationCapabilityState();
  Future<void> writeTaskAllocationCapabilityState(bool enabled);
  Future<bool?> readTodoRecurrenceCapabilityState();
  Future<void> writeTodoRecurrenceCapabilityState(bool enabled);
  Future<bool?> readTaskInstanceStateCapabilityState();
  Future<void> writeTaskInstanceStateCapabilityState(bool enabled);

  /// Whether the server dataset has been scanned with reminder / tag /
  /// attachment records enabled. Null on a client that upgraded from a build
  /// which never declared the capability: its cursor may already sit past
  /// rows the server withheld, so the first round must rescan from zero.
  Future<bool?> readReminderTagAttachmentCapabilityState();
  Future<void> writeReminderTagAttachmentCapabilityState(bool enabled);

  /// Whether this device has already pushed its calendars as entities to a
  /// server that understands them. Null on a build that predates calendar
  /// sync: its calendars were never sent, so the first round must queue them
  /// even though nothing about them changed locally.
  Future<bool?> readCalendarEntityState();
  Future<void> writeCalendarEntityState(bool enabled);

  /// Identity/server switch: a watermark only means anything relative to
  /// the dataset it was raised against (account_provider resets it there).
  Future<void> clear();
}

class PrefsSyncCursorStore implements SyncCursorStore {
  PrefsSyncCursorStore(this._prefs);

  static const _key = 'sync_pull_cursor';
  static const _taskAllocationCapabilityKey =
      'sync_task_allocation_capability_enabled';
  static const _todoRecurrenceCapabilityKey =
      'sync_todo_recurrence_capability_enabled';
  static const _taskInstanceStateCapabilityKey =
      'sync_task_instance_state_capability_enabled';
  static const _reminderTagAttachmentCapabilityKey =
      'sync_reminder_tag_attachment_capability_enabled';
  static const _calendarEntityKey = 'sync_calendar_entity_enabled';

  final SharedPreferences _prefs;

  @override
  Future<int?> read() async => _prefs.getInt(_key);

  @override
  Future<void> write(int cursor) => _prefs.setInt(_key, cursor);

  @override
  Future<bool?> readTaskAllocationCapabilityState() async =>
      _prefs.getBool(_taskAllocationCapabilityKey);

  @override
  Future<void> writeTaskAllocationCapabilityState(bool enabled) =>
      _prefs.setBool(_taskAllocationCapabilityKey, enabled);

  @override
  Future<bool?> readTodoRecurrenceCapabilityState() async =>
      _prefs.getBool(_todoRecurrenceCapabilityKey);

  @override
  Future<void> writeTodoRecurrenceCapabilityState(bool enabled) =>
      _prefs.setBool(_todoRecurrenceCapabilityKey, enabled);

  @override
  Future<bool?> readTaskInstanceStateCapabilityState() async =>
      _prefs.getBool(_taskInstanceStateCapabilityKey);

  @override
  Future<void> writeTaskInstanceStateCapabilityState(bool enabled) =>
      _prefs.setBool(_taskInstanceStateCapabilityKey, enabled);

  @override
  Future<bool?> readReminderTagAttachmentCapabilityState() async =>
      _prefs.getBool(_reminderTagAttachmentCapabilityKey);

  @override
  Future<void> writeReminderTagAttachmentCapabilityState(bool enabled) =>
      _prefs.setBool(_reminderTagAttachmentCapabilityKey, enabled);

  @override
  Future<bool?> readCalendarEntityState() async =>
      _prefs.getBool(_calendarEntityKey);

  @override
  Future<void> writeCalendarEntityState(bool enabled) =>
      _prefs.setBool(_calendarEntityKey, enabled);

  @override
  Future<void> clear() async {
    await _prefs.remove(_key);
    await _prefs.remove(_taskAllocationCapabilityKey);
    await _prefs.remove(_todoRecurrenceCapabilityKey);
    await _prefs.remove(_taskInstanceStateCapabilityKey);
    await _prefs.remove(_reminderTagAttachmentCapabilityKey);
  }
}

abstract class SyncTokenStore {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clear();
}

extension SyncTokenStoreX on SyncTokenStore {
  /// The engine only runs when a refresh token exists — login (T6) writes
  /// both tokens; logout clears them and stops the rounds.
  Future<bool> isConfigured() async => (await readRefreshToken()) != null;
}

class SecureSyncTokenStore implements SyncTokenStore {
  const SecureSyncTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'accessToken';
  static const _refreshKey = 'refreshToken';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

Future<String> loadOrCreateDeviceId(
  SharedPreferences prefs, {
  String? accountIdentity,
}) async {
  final key = accountIdentity != null && accountIdentity.isNotEmpty
      ? 'sync_device_id_${accountIdentity.hashCode.abs()}'
      : 'sync_device_id';
  final existing = prefs.getString(key);
  if (existing != null) return existing;
  final id = const Uuid().v7();
  await prefs.setString(key, id);
  return id;
}

/// Server payload of a record as of the last apply (push result /
/// piggyback / pull) — the base the engine diffs local edits against.
class SyncSnapshot {
  const SyncSnapshot({required this.rev, required this.payload});

  final int rev;
  final Map<String, Object?> payload;
}

/// Keeps one snapshot per synced record so pushes carry dirty fields
/// only (the server's per-field LWW, lww.dart, assumes that; a full-
/// payload push would overwrite keys the sender never touched).
abstract class SyncSnapshotStore {
  Future<SyncSnapshot?> read(String recordId);
  Future<void> write(String recordId, SyncSnapshot snapshot);
  Future<void> remove(String recordId);

  /// Identity/server switch: snapshots are the diff base against the OLD
  /// server's truth — keeping them would silently swallow fields the new
  /// dataset never had.
  Future<void> clear();
}

class PrefsSyncSnapshotStore implements SyncSnapshotStore {
  PrefsSyncSnapshotStore(this._prefs);

  static const _prefix = 'sync_snapshot_';

  final SharedPreferences _prefs;

  @override
  Future<SyncSnapshot?> read(String recordId) async {
    final raw = _prefs.getString('$_prefix$recordId');
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final rev = json['rev'];
      final payload = json['payload'];
      if (rev is! int || payload is! Map<String, dynamic>) return null;
      return SyncSnapshot(rev: rev, payload: payload);
    } on FormatException {
      return null;
    } on TypeError {
      // Corrupt but parseable JSON of the wrong shape (e.g. a bare
      // int/list under the key) fails the `as Map` cast, not jsonDecode.
      return null;
    }
  }

  @override
  Future<void> write(String recordId, SyncSnapshot snapshot) =>
      _prefs.setString(
        '$_prefix$recordId',
        jsonEncode({'rev': snapshot.rev, 'payload': snapshot.payload}),
      );

  @override
  Future<void> remove(String recordId) => _prefs.remove('$_prefix$recordId');

  @override
  Future<void> clear() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix));
    for (final key in keys.toList()) {
      await _prefs.remove(key);
    }
  }
}
