import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/domain/providers/locale_provider.dart';
import 'package:dayspark/infrastructure/platform/notification_service.dart';

/// F06: the headless isolate must turn an iOS Snooze action into a real
/// notification on the Snooze slot, without the UI or Riverpod.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 6, 1, 12);
  late List<BackgroundSnooze> delivered;

  setUp(() {
    SharedPreferences.setMockInitialValues({appLocalePrefKey: 'en'});
    delivered = <BackgroundSnooze>[];
  });

  NotificationResponse response({String? actionId, String? payload}) =>
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        id: 17,
        actionId: actionId,
        payload: payload,
      );

  String seriesPayload({
    int reminderId = 7,
    String? occurrenceId = 'v2:DATE:2026-06-01',
    String parentType = 'todo',
    int parentId = 3,
  }) => NotificationPayload(
    parentType: parentType,
    parentId: parentId,
    reminderId: reminderId,
    occurrenceId: occurrenceId,
    kind: NotificationKind.series,
    fireAt: DateTime(2026, 6, 1, 11),
  ).encode();

  Future<void> run(
    NotificationResponse response, {
    BackgroundParent parent = const BackgroundParent(
      allowed: true,
      title: 'Write report',
    ),
  }) => NotificationService.handleBackgroundResponse(
    response,
    clock: () => now,
    resolveParent: (_) async => parent,
    deliver: (snooze) async => delivered.add(snooze),
  );

  test(
    'Snooze schedules one hour later on its own slot with real identity',
    () async {
      await run(
        response(
          actionId: NotificationActions.snooze,
          payload: seriesPayload(),
        ),
      );

      expect(delivered, hasLength(1));
      final snooze = delivered.single;
      expect(snooze.id, snoozeSlotId(7));
      expect(snooze.fireAt, now.add(const Duration(hours: 1)));
      expect(snooze.title, 'Write report');
      expect(snooze.body, 'Snoozed reminder');
      expect(snooze.payload.kind, NotificationKind.snooze);
      expect(snooze.payload.parentType, 'todo');
      expect(snooze.payload.parentId, 3);
      expect(snooze.payload.reminderId, 7);
      expect(snooze.payload.occurrenceId, 'v2:DATE:2026-06-01');
      expect(snooze.payload.fireAt, snooze.fireAt);
      // The encoded payload round-trips, so the next reconcile can identify it.
      expect(
        NotificationPayload.tryParse(snooze.payload.encode())?.isLegacy,
        isFalse,
      );
    },
  );

  test(
    'Snoozing a snooze notification keeps the occurrence identity',
    () async {
      final snoozePayload = NotificationPayload(
        parentType: 'event',
        parentId: 4,
        reminderId: 9,
        occurrenceId: '2026-06-01T09:00:00.000',
        kind: NotificationKind.snooze,
        fireAt: DateTime(2026, 6, 1, 12),
      ).encode();
      await run(
        response(actionId: NotificationActions.snooze, payload: snoozePayload),
        parent: const BackgroundParent(allowed: true, title: 'Dentist'),
      );

      expect(delivered.single.id, snoozeSlotId(9));
      expect(delivered.single.payload.kind, NotificationKind.snooze);
      expect(delivered.single.payload.occurrenceId, '2026-06-01T09:00:00.000');
    },
  );

  test('a legacy payload still snoozes but is rewritten as v2', () async {
    await run(
      response(actionId: NotificationActions.snooze, payload: 'todo:3:7'),
    );

    final snooze = delivered.single;
    expect(snooze.id, snoozeSlotId(7));
    expect(snooze.payload.kind, NotificationKind.snooze);
    expect(snooze.payload.isLegacy, isFalse);
  });

  test('a deleted or mismatched parent aborts the action', () async {
    await run(
      response(actionId: NotificationActions.snooze, payload: seriesPayload()),
      parent: const BackgroundParent(allowed: false),
    );

    expect(delivered, isEmpty);
  });

  test(
    'a failed database read keeps the action with a localized fallback',
    () async {
      await run(
        response(
          actionId: NotificationActions.snooze,
          payload: seriesPayload(),
        ),
        parent: const BackgroundParent(allowed: true),
      );

      expect(delivered.single.title, 'Task Reminder');
      expect(delivered.single.body, 'Snoozed reminder');
    },
  );

  test('only the Snooze action is handled in the background isolate', () async {
    var resolved = false;
    for (final actionId in <String?>[
      null,
      NotificationActions.markComplete,
      'unknown',
    ]) {
      await NotificationService.handleBackgroundResponse(
        response(actionId: actionId, payload: seriesPayload()),
        clock: () => now,
        resolveParent: (_) async {
          resolved = true;
          return const BackgroundParent(allowed: true, title: 'x');
        },
        deliver: (snooze) async => delivered.add(snooze),
      );
    }

    expect(resolved, isFalse);
    expect(delivered, isEmpty);
  });

  test(
    'garbage, missing reminder ids and out-of-range ids do nothing',
    () async {
      for (final payload in <String?>[
        null,
        'garbage',
        'todo:3',
        // kMaxReminderId + 1 would overflow the signed 32-bit slot id.
        'todo:3:${kMaxReminderId + 1}',
      ]) {
        await run(
          response(actionId: NotificationActions.snooze, payload: payload),
        );
      }

      expect(delivered, isEmpty);
    },
  );
}
