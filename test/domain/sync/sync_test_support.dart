import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/domain/sync/sync_api_client.dart';
import 'package:dayspark/domain/sync/sync_config.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';

class MemoryCursorStore implements SyncCursorStore {
  int? value;
  bool? taskAllocationCapabilityEnabled = true;
  bool? todoRecurrenceCapabilityEnabled = true;
  bool? taskInstanceStateCapabilityEnabled = true;
  bool? reminderTagAttachmentCapabilityEnabled = true;
  bool? calendarEntityEnabled = true;

  MemoryCursorStore([this.value]);

  @override
  Future<int?> read() async => value;

  @override
  Future<void> write(int cursor) async {
    value = cursor;
  }

  @override
  Future<bool?> readTaskAllocationCapabilityState() async =>
      taskAllocationCapabilityEnabled;

  @override
  Future<void> writeTaskAllocationCapabilityState(bool enabled) async {
    taskAllocationCapabilityEnabled = enabled;
  }

  @override
  Future<bool?> readTodoRecurrenceCapabilityState() async =>
      todoRecurrenceCapabilityEnabled;

  @override
  Future<void> writeTodoRecurrenceCapabilityState(bool enabled) async {
    todoRecurrenceCapabilityEnabled = enabled;
  }

  @override
  Future<bool?> readTaskInstanceStateCapabilityState() async =>
      taskInstanceStateCapabilityEnabled;

  @override
  Future<void> writeTaskInstanceStateCapabilityState(bool enabled) async {
    taskInstanceStateCapabilityEnabled = enabled;
  }

  @override
  Future<bool?> readCalendarEntityState() async => calendarEntityEnabled;

  @override
  Future<void> writeCalendarEntityState(bool enabled) async {
    calendarEntityEnabled = enabled;
  }

  @override
  Future<bool?> readReminderTagAttachmentCapabilityState() async =>
      reminderTagAttachmentCapabilityEnabled;

  @override
  Future<void> writeReminderTagAttachmentCapabilityState(bool enabled) async {
    reminderTagAttachmentCapabilityEnabled = enabled;
  }

  @override
  Future<void> clear() async {
    value = null;
    taskAllocationCapabilityEnabled = null;
    todoRecurrenceCapabilityEnabled = null;
    taskInstanceStateCapabilityEnabled = null;
    reminderTagAttachmentCapabilityEnabled = null;
  }
}

class MemoryTokenStore implements SyncTokenStore {
  MemoryTokenStore({this.access, this.refresh});

  String? access;
  String? refresh;

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

class MemorySnapshotStore implements SyncSnapshotStore {
  final Map<String, SyncSnapshot> values = {};

  @override
  Future<SyncSnapshot?> read(String recordId) async => values[recordId];

  @override
  Future<void> write(String recordId, SyncSnapshot snapshot) async {
    values[recordId] = snapshot;
  }

  @override
  Future<void> remove(String recordId) async {
    values.remove(recordId);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

/// Scriptable SyncApiClient — the engine's fake server. Push and pull
/// responses default to benign no-ops; tests override via [onPush]/[onPull].
/// Builds one push result per op. Every write now also queues its calendar
/// entity (§23), so a test that only cares about the event/todo op must still
/// answer the rest — an unanswered op stays in the outbox and fails the next
/// assertion for an unrelated reason.
///
/// [onFocus] replaces the answer for ops of [focus]; everything else is
/// acknowledged with a synthetic server record so it settles.
List<OpResult> answerOps(
  PushRequest request, {
  RecordType? focus,
  OpResult Function(PushOp op)? onFocus,
}) {
  return [
    for (final op in request.ops)
      if (op.type == focus && onFocus != null)
        onFocus(op)
      else
        OpResult(
          opId: op.opId,
          status: OpStatus.applied,
          serverRecord: SyncRecord(
            id: op.recordId,
            type: op.type,
            payload: op.fields ?? const <String, Object?>{},
            rev: 1,
            deleted: false,
            serverTs: DateTime.utc(2026, 9, 23, 10),
          ),
        ),
  ];
}

class FakeSyncApiClient implements SyncApiClient {
  final List<PushRequest> pushCalls = [];

  /// When set, [push] throws it — the seam for failure-classification tests.
  Object? pushError;
  final List<int> pullCalls = [];
  PushResponse Function(PushRequest request)? onPush;
  PullResponse Function(int cursor)? onPull;
  List<String> serverCapabilities = const [
    SyncCapability.taskAllocationV1,
    SyncCapability.todoRecurrenceV1,
    SyncCapability.reminderTagAttachmentV1,
    SyncCapability.calendarV1,
  ];
  final StreamController<int> cursorController =
      StreamController<int>.broadcast();

  @override
  Future<SyncCapabilitiesResponse> fetchServerCapabilities() async =>
      SyncCapabilitiesResponse(capabilities: serverCapabilities);

  @override
  Future<PushResponse> push(PushRequest request) async {
    pushCalls.add(request);
    final failure = pushError;
    if (failure != null) throw failure;
    final handler = onPush;
    if (handler != null) return handler(request);
    return PushResponse(
      results: [
        for (final op in request.ops)
          OpResult(opId: op.opId, status: OpStatus.applied),
      ],
      piggyback: const [],
      cursor: request.cursor ?? 0,
    );
  }

  @override
  Future<PullResponse> pull(int cursor, {int limit = 100}) async {
    pullCalls.add(cursor);
    final handler = onPull;
    if (handler != null) return handler(cursor);
    return PullResponse(changes: const [], nextCursor: cursor, hasMore: false);
  }

  @override
  Stream<int> openCursorStream() => cursorController.stream;
}

class FakeTransport implements SyncTransport {
  int pushCalls = 0;
  int refreshCalls = 0;
  final List<String> authorizationHeaders = [];

  /// When true every /sync/push response is 401 (even after refresh).
  bool alwaysPush401 = false;
  bool capabilitiesEndpointMissing = false;

  @override
  Future<SyncHttpResponse> send({
    required String method,
    required String path,
    Map<String, String> headers = const {},
    Object? body,
  }) async {
    if (path == '/sync/capabilities') {
      return SyncHttpResponse(
        statusCode: capabilitiesEndpointMissing ? 404 : 200,
        body: jsonEncode({
          'capabilities': capabilitiesEndpointMissing
              ? <String>[]
              : <String>[
                  SyncCapability.taskAllocationV1,
                  SyncCapability.todoRecurrenceV1,
                ],
        }),
      );
    }
    if (path.startsWith('/auth/refresh')) {
      refreshCalls++;
      final decoded = body is String
          ? jsonDecode(body) as Map<String, dynamic>
          : body! as Map<String, dynamic>;
      if (decoded['refreshToken'] == 'refresh-1') {
        return SyncHttpResponse(
          statusCode: 200,
          body: jsonEncode({
            'accessToken': 'access-2',
            'refreshToken': 'refresh-2',
            'tokenType': 'Bearer',
            'expiresIn': 900,
          }),
        );
      }
      return SyncHttpResponse(
        statusCode: 401,
        body: jsonEncode({
          'error': {'code': 'unauthorized', 'message': 'invalid refresh token'},
        }),
      );
    }
    if (path.startsWith('/sync/push')) {
      pushCalls++;
      final auth = headers['authorization'];
      authorizationHeaders.add(auth ?? '');
      if (!alwaysPush401 && auth == 'Bearer access-2') {
        return SyncHttpResponse(
          statusCode: 200,
          body: jsonEncode({
            'results': <Object>[],
            'piggyback': <Object>[],
            'cursor': 0,
          }),
        );
      }
      return SyncHttpResponse(
        statusCode: 401,
        body: jsonEncode({
          'error': {'code': 'unauthorized', 'message': 'expired'},
        }),
      );
    }
    // Blob delete travels on the JSON control plane, not the binary one.
    if (method == 'DELETE' && path.startsWith('/attachments/')) {
      if (offlineDeletes) throw const SyncTransportException(0);
      blobs.remove(_refOf(path));
      return SyncHttpResponse(
        statusCode: 200,
        body: jsonEncode({'deleted': true}),
      );
    }
    throw StateError('unexpected path: $path');
  }

  /// Blobs the fake "server" holds, keyed by the ref it handed out.
  final Map<String, List<int>> blobs = <String, List<int>>{};
  int _blobSeq = 0;

  /// Blob-plane failures, toggled independently of the control plane so a
  /// test can exercise "row synced, file not uploaded yet".
  bool offlineUploads = false;
  bool offlineDeletes = false;

  @override
  Future<SyncHttpResponse> sendBytes({
    required String method,
    required String path,
    Map<String, String> headers = const {},
    required List<int> body,
  }) async {
    if (offlineUploads && path == '/attachments/upload') {
      throw const SyncTransportException(0);
    }
    if (offlineDeletes && method == 'DELETE') {
      throw const SyncTransportException(0);
    }
    if (path == '/attachments/upload') {
      final ref = 'blob-${++_blobSeq}';
      blobs[ref] = List<int>.of(body);
      return SyncHttpResponse(
        statusCode: 200,
        body: jsonEncode({'serverFileRef': ref, 'fileSize': body.length}),
      );
    }
    if (method == 'DELETE' && path.startsWith('/attachments/')) {
      blobs.remove(_refOf(path));
      return SyncHttpResponse(
        statusCode: 200,
        body: jsonEncode({'deleted': true}),
      );
    }
    throw StateError('unexpected blob path: $path');
  }

  @override
  Future<List<int>> fetchBytes({
    required String path,
    Map<String, String> headers = const {},
  }) async {
    final bytes = blobs[_refOf(path)];
    if (bytes == null) throw const SyncTransportException(404);
    return bytes;
  }

  String _refOf(String path) =>
      Uri.decodeComponent(path.substring('/attachments/'.length));

  @override
  Future<Stream<List<int>>> openStream({
    required String path,
    Map<String, String> headers = const {},
  }) async {
    throw StateError('SSE not under test here');
  }
}

PushResponse appliedPush(PushRequest request, {SyncRecord? serverRecord}) {
  return PushResponse(
    results: [
      for (final op in request.ops)
        OpResult(
          opId: op.opId,
          status: OpStatus.applied,
          serverRecord: serverRecord,
        ),
    ],
    piggyback: const [],
    cursor: request.cursor ?? 0,
  );
}

Future<void> waitUntil(bool Function() condition, {String? reason}) async {
  for (var i = 0; i < 200; i++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  fail(reason ?? 'condition not met in time');
}
