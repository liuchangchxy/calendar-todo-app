import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/infrastructure/platform/notification_gateway.dart';

/// One notification the fake OS is holding.
///
/// [payload] is the parsed form of [rawPayload]; it is null when the raw text
/// cannot be understood (e.g. a plugin that reports no payload at all).
final class FakeOsEntry {
  const FakeOsEntry({
    required this.id,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.rawPayload,
    required this.payload,
  });

  final int id;
  final DateTime fireAt;
  final String title;
  final String body;
  final String? rawPayload;
  final NotificationPayload? payload;
}

/// A stateful in-memory OS that implements [NotificationGateway].
///
/// The point of this fake is that it is the *OS*, not the app: it keeps its
/// pending notifications across [restart], it can [deliver] one the way the
/// platform would, and it can fail the next platform call so retry behaviour
/// is observable. Nothing here looks at the app's in-memory bookkeeping.
final class FakeNotificationOs implements NotificationGateway {
  FakeNotificationOs({this.supportsScheduling = true});

  /// When false the OS still records attempts (so "did the app even try?" is
  /// observable) but a real device would silently drop the schedule.
  @override
  final bool supportsScheduling;

  @override
  int get notificationBudget => supportsScheduling ? 56 : 0;

  R9NotificationPermission permission = R9NotificationPermission.granted;

  @override
  Future<R9NotificationPermission> notificationPermission() async => permission;

  final Map<int, FakeOsEntry> _entries = <int, FakeOsEntry>{};

  /// Attempts, including ones that threw. This is how "the reconciler must not
  /// count a failed platform call as scheduled" is observed.
  int scheduleCalls = 0;
  int cancelCalls = 0;
  int snoozeCalls = 0;

  /// Every fireAt that was successfully stored, in call order.
  final List<DateTime> scheduledFireAts = <DateTime>[];

  /// Next scheduling attempt throws once, then succeeds.
  bool failNextSchedule = false;

  /// Next cancel attempt throws once, then succeeds.
  bool failNextCancel = false;

  void resetCalls() {
    scheduleCalls = 0;
    cancelCalls = 0;
    snoozeCalls = 0;
    scheduledFireAts.clear();
  }

  Set<int> get ids => _entries.keys.toSet();

  List<FakeOsEntry> get pendingEntries {
    final values = _entries.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return values;
  }

  FakeOsEntry? entryFor(int id) => _entries[id];

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    return <PendingNotification>[
      for (final entry in pendingEntries)
        PendingNotification(
          id: entry.id,
          title: entry.title,
          body: entry.body,
          payload: entry.payload,
        ),
    ];
  }

  @override
  Future<void> scheduleNotification(ScheduledNotification notification) async {
    _throwIfScheduledToFail();
    final raw = notification.payload.encode();
    _entries[notification.id] = FakeOsEntry(
      id: notification.id,
      fireAt: notification.fireAt,
      title: notification.title,
      body: notification.body,
      rawPayload: raw,
      payload: NotificationPayload.tryParse(raw),
    );
    scheduledFireAts.add(notification.fireAt);
  }

  @override
  Future<void> scheduleFromReminder(
    Reminder reminder, {
    required String eventReminderTitle,
    required String todoReminderTitle,
    required String eventReminderBody,
    required String todoReminderBody,
    String? occurrenceId,
  }) async {
    _throwIfScheduledToFail();
    final isEvent = reminder.parentType == 'event';
    final payload = NotificationPayload(
      parentType: reminder.parentType,
      parentId: reminder.parentId,
      reminderId: reminder.id,
      occurrenceId: occurrenceId,
    );
    final raw = payload.encode();
    _entries[reminder.id] = FakeOsEntry(
      id: reminder.id,
      fireAt: reminder.triggerTime,
      title: isEvent ? eventReminderTitle : todoReminderTitle,
      body: isEvent ? eventReminderBody : todoReminderBody,
      rawPayload: raw,
      payload: NotificationPayload.tryParse(raw),
    );
    scheduledFireAts.add(reminder.triggerTime);
  }

  @override
  Future<void> cancel(int id) async {
    cancelCalls++;
    if (failNextCancel) {
      failNextCancel = false;
      throw StateError('fake OS: cancel($id) failed');
    }
    _entries.remove(id);
  }

  @override
  Future<void> snooze({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    snoozeCalls++;
    _entries[id] = FakeOsEntry(
      id: id,
      fireAt: scheduledTime,
      title: title,
      body: body,
      rawPayload: payload,
      payload: payload == null ? null : NotificationPayload.tryParse(payload),
    );
    scheduledFireAts.add(scheduledTime);
  }

  /// Seed a pending notification directly, e.g. a legacy payload left over
  /// from an older app version.
  void seedRaw({
    required int id,
    required String rawPayload,
    required DateTime fireAt,
    String title = '',
    String body = '',
  }) {
    _entries[id] = FakeOsEntry(
      id: id,
      fireAt: fireAt,
      title: title,
      body: body,
      rawPayload: rawPayload,
      payload: NotificationPayload.tryParse(rawPayload),
    );
  }

  /// Simulate the OS firing [id]: it is delivered and leaves the pending set.
  void deliver(int id) {
    _entries.remove(id);
  }

  /// The OS survives an app restart; only the app's memory is lost. This is a
  /// no-op on purpose, so a test can construct a new reconciler against this
  /// same fake and still see the notifications the OS is holding.
  void restart() {}

  void _throwIfScheduledToFail() {
    scheduleCalls++;
    if (failNextSchedule) {
      failNextSchedule = false;
      throw StateError('fake OS: schedule failed');
    }
  }
}
