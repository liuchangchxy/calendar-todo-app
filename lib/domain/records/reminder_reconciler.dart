import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/locale_provider.dart';
import 'package:dayspark/domain/providers/reminders_provider.dart';
import 'package:dayspark/domain/records/record_change.dart';
import 'package:dayspark/domain/records/reminder_planner.dart';
import 'package:dayspark/infrastructure/platform/alarm_service.dart';
import 'package:dayspark/infrastructure/platform/notification_gateway.dart';

/// Reconciles database facts with the notifications the OS actually holds.
///
/// There is deliberately no in-process advance timer and no in-memory
/// "already scheduled" ledger. Correctness comes from recomputing the desired
/// set from a database snapshot and diffing it against
/// [NotificationGateway.pendingNotifications] after every relevant event
/// (startup, resume, write batch, locale/alarm change, notification action).
/// A crash between two platform calls simply leaves the next run to converge.
final class ReminderReconciler {
  ReminderReconciler({
    required AppDatabase db,
    required NotificationGateway notifications,
    DateTime Function()? clock,
    int? budget,
  }) : _db = db,
       _notifications = notifications,
       _clock = clock ?? DateTime.now,
       _budget = budget;

  final AppDatabase _db;
  final NotificationGateway _notifications;
  final DateTime Function() _clock;

  /// Global notification capacity. Null means "ask the delivery backend" —
  /// capacity belongs to the backend, not to the process host.
  final int? _budget;

  /// All triggers share one serial queue: a batch, a locale change and a
  /// resume can never diff the same snapshot concurrently. A failure in one
  /// action must not block the queue forever.
  Future<void> _tail = Future<void>.value();

  Future<void> handle(List<RecordChange> batch) => _enqueue(_reconcile);

  Future<void> reconcileAll() => _enqueue(_reconcile);

  Future<void> onLocaleChanged() => _enqueue(_reconcile);

  Future<void> onAlarmEnabled() => _enqueue(_reconcile);

  Future<void> onAppResumed() => _enqueue(_reconcile);

  Future<void> _enqueue(Future<void> Function() action) {
    final guarded = _tail.then((_) => action()).catchError((Object e) {
      debugPrint('reminder_reconciler: $e');
    });
    _tail = guarded;
    return guarded;
  }

  Future<void> _reconcile() async {
    if (!_notifications.supportsScheduling) {
      // Windows (this build's stub), Linux and Web cannot deliver a local
      // notification. Schedule nothing and claim nothing.
      return;
    }

    final permission = await _notifications.notificationPermission();
    if (permission == R9NotificationPermission.notGranted) {
      // Delivery is denied. Nothing scheduled now can fire, and the contract
      // says the pending set must be empty rather than "scheduled but muted".
      // A later grant + resume re-converges.
      final held = await _pendingNotifications();
      for (final row in held) {
        await _cancel(row.id);
      }
      return;
    }
    final now = _clock();
    final todos = await _db.select(_db.todos).get();
    final events = await _db.select(_db.events).get();
    final reminders = await (_db.select(
      _db.reminders,
    )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
    final instanceStates = await _db.select(_db.taskInstanceStates).get();

    final locale = await resolveAppLocale();
    final strings = await loadNotificationStrings(locale: locale);
    final reminderStrings = ReminderStrings(
      eventTitle: strings.eventReminderTitle,
      todoTitle: strings.todoReminderTitle,
      eventBody: strings.eventReminderBody,
      todoBody: strings.todoReminderBody,
    );

    final pending = await _pendingNotifications();
    final pendingById = {for (final row in pending) row.id: row};

    // Snoozes are independent entities. Validate them first: an invalid one is
    // cancelled, a valid one is preserved and counts against the budget.
    final validSnoozes = <PendingNotification>[];
    for (final row in pending) {
      final payload = row.payload;
      if (payload == null || payload.isLegacy) continue;
      if (payload.kind != NotificationKind.snooze) continue;
      final reminderId = payload.reminderId;
      final valid =
          reminderId != null &&
          ReminderPlanner.isSnoozeStillValid(
            todos: todos,
            events: events,
            reminders: reminders,
            instanceStates: instanceStates,
            reminderId: reminderId,
            occurrenceId: payload.occurrenceId,
          );
      if (valid) {
        validSnoozes.add(row);
      } else {
        await _cancel(row.id);
        pendingById.remove(row.id);
      }
    }

    final budget = _budget ?? _notifications.notificationBudget;
    final seriesBudget = budget - validSnoozes.length;
    final desiredPlan = ReminderPlanner.plan(
      todos: todos,
      events: events,
      reminders: reminders,
      instanceStates: instanceStates,
      now: now,
      budget: seriesBudget,
      strings: reminderStrings,
    );

    final desiredById = {for (final n in desiredPlan.desired) n.id: n};

    // Fill what is missing or changed. Compare content, not just the instant:
    // a rule/recurrence change can keep the same fire time while changing the
    // occurrence identity, and a locale change changes the baked-in strings.
    for (final desired in desiredPlan.desired) {
      final current = pendingById[desired.id];
      if (current != null && _matches(current, desired)) continue;
      try {
        await _notifications.scheduleNotification(desired);
        debugPrint(
          'reminder_reconciler: scheduled ${desired.id} for '
          '${desired.fireAt.toIso8601String()}',
        );
      } catch (error) {
        // Never treat a failed call as scheduled: the next run sees it still
        // missing and retries.
        debugPrint(
          'reminder_reconciler: schedule ${desired.id} failed: $error',
        );
      }
    }

    // Cancel everything this app holds that is no longer desired. Legacy
    // payloads are cancelled here, which is also the migration path for old
    // single-slot notifications and old Snoozes.
    //
    // `pending` is the pre-schedule snapshot: an id in `desiredIds` was just
    // (re)written above, so its old payload is already gone. Cancelling it here
    // would delete the notification we just scheduled — on upgrade an old
    // reminder id can collide with a new slot id (`reminder 17` → slot 17).
    final desiredIds = desiredById.keys.toSet();
    for (final row in pending) {
      if (desiredIds.contains(row.id)) continue;
      final payload = row.payload;
      if (validSnoozes.any((snooze) => snooze.id == row.id)) continue;
      if (payload == null || payload.isLegacy) {
        await _cancel(row.id);
        continue;
      }
      if (payload.kind == NotificationKind.series) {
        await _cancel(row.id);
      }
    }

    await _reconcileSystemAlarms(desiredPlan.desired, validSnoozes);
  }

  Future<List<PendingNotification>> _pendingNotifications() async {
    try {
      return await _notifications.pendingNotifications();
    } catch (error) {
      // A failed read cannot prove anything is absent, but scheduling the
      // desired set is still idempotent; cancellation waits for a later run.
      debugPrint('reminder_reconciler: pending read failed: $error');
      return const <PendingNotification>[];
    }
  }

  bool _matches(PendingNotification current, ScheduledNotification desired) {
    final payload = current.payload;
    if (payload == null || payload.isLegacy) return false;
    if (payload.kind != desired.payload.kind) return false;
    if (payload.parentType != desired.payload.parentType) return false;
    if (payload.parentId != desired.payload.parentId) return false;
    if (payload.reminderId != desired.payload.reminderId) return false;
    if (payload.occurrenceId != desired.payload.occurrenceId) return false;
    final fireAt = payload.fireAt;
    if (fireAt == null || !fireAt.isAtSameMomentAs(desired.fireAt)) {
      return false;
    }
    return current.title == desired.title && current.body == desired.body;
  }

  Future<void> _cancel(int id) async {
    try {
      await _notifications.cancel(id);
      debugPrint('reminder_reconciler: cancelled $id');
    } catch (error) {
      debugPrint('reminder_reconciler: cancel $id failed: $error');
    }
  }

  /// The system-alarm backend is a *delivery* choice over the same desired
  /// set, never a second source of truth. It is reconciled by id against the
  /// alarms the plugin actually holds, which also clears the previous fix-offset
  /// id scheme.
  Future<void> _reconcileSystemAlarms(
    List<ScheduledNotification> series,
    List<PendingNotification> snoozes,
  ) async {
    final requests = <AlarmRequest>[
      for (final notification in series)
        AlarmRequest(
          id: notification.id,
          dateTime: notification.fireAt,
          title: notification.title,
          body: notification.body,
        ),
    ];
    for (final snooze in snoozes) {
      final fireAt = snooze.payload?.fireAt;
      if (fireAt == null || !fireAt.isAfter(_clock())) continue;
      requests.add(
        AlarmRequest(
          id: snooze.id,
          dateTime: fireAt,
          title: snooze.title,
          body: snooze.body,
        ),
      );
    }
    try {
      await AlarmService.reconcile(requests);
    } catch (error) {
      debugPrint('reminder_reconciler: alarm reconcile failed: $error');
    }
  }
}
