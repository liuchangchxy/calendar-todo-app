import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/infrastructure/platform/notification_service.dart';

/// Bridges the new [NotificationGateway] surface onto a mocktail mock of the
/// legacy [NotificationService] surface.
///
/// Existing suites assert at the "which reminder row" level (`Reminder.id`,
/// `cancel(reminderId)`), while the reconciler now addresses stable OS slots
/// (`reminderId * stride + rank`). This adapter translates slots back to
/// reminder ids so those behaviour assertions keep their meaning, and keeps an
/// in-memory pending set so idempotency/restart are observable. It is test
/// infrastructure only; production uses [NotificationService] directly.
final class TestNotificationGateway implements NotificationService {
  TestNotificationGateway(this.service);

  final NotificationService service;

  /// What the "OS" currently holds, keyed by slot id.
  final Map<int, ScheduledNotification> held = <int, ScheduledNotification>{};

  void clearHeld() => held.clear();

  @override
  bool get supportsScheduling => true;

  @override
  int get notificationBudget => 56;

  @override
  Future<R9NotificationPermission> notificationPermission() async =>
      R9NotificationPermission.granted;

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    return <PendingNotification>[
      for (final notification in held.values)
        PendingNotification(
          id: notification.id,
          title: notification.title,
          body: notification.body,
          payload: notification.payload,
        ),
    ];
  }

  @override
  Future<void> scheduleNotification(ScheduledNotification notification) async {
    await service.scheduleFromReminder(
      Reminder(
        id: notification.payload.reminderId!,
        parentType: notification.payload.parentType,
        parentId: notification.payload.parentId,
        triggerTime: notification.fireAt,
        isTriggered: false,
        serverRev: 0,
      ),
      eventReminderTitle: notification.title,
      todoReminderTitle: notification.title,
      eventReminderBody: notification.body,
      todoReminderBody: notification.body,
      occurrenceId: notification.payload.occurrenceId,
    );
    held[notification.id] = notification;
  }

  @override
  Future<void> cancel(int id) async {
    final reminderId = id ~/ kReminderSlotStride;
    await service.cancel(reminderId > 0 ? reminderId : id);
    held.remove(id);
  }

  @override
  Future<void> scheduleFromReminder(
    Reminder reminder, {
    required String eventReminderTitle,
    required String todoReminderTitle,
    required String eventReminderBody,
    required String todoReminderBody,
    String? occurrenceId,
  }) {
    return service.scheduleFromReminder(
      reminder,
      eventReminderTitle: eventReminderTitle,
      todoReminderTitle: todoReminderTitle,
      eventReminderBody: eventReminderBody,
      todoReminderBody: todoReminderBody,
      occurrenceId: occurrenceId,
    );
  }

  @override
  Future<void> snooze({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) {
    return service.snooze(
      id: id,
      title: title,
      body: body,
      scheduledTime: scheduledTime,
      payload: payload,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      service.noSuchMethod(invocation);
}
