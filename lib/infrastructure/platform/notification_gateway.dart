import 'dart:convert' show JsonEncoder, jsonDecode;

import 'package:dayspark/core/utils/platform_target.dart';
import 'package:dayspark/data/local/database/app_database.dart';

/// The number of local notifications this platform can hold for reminders.
///
/// iOS and macOS share a hard 64-pending limit; leave room for Snoozes and
/// other system notifications. Android has no single hard limit, but Samsung's
/// reported 500-alarm cap, Doze and boot re-scheduling all argue for restraint.
int platformNotificationBudget() {
  if (isAndroid) return 128;
  if (isIOS || isMacOS) return 56;
  return 0;
}

/// What the OS — not this page — says about notification permission.
///
/// `notGranted` covers both "never asked" and "denied": the platform APIs
/// expose the current answer, not the history, and claiming to know which one
/// it is would be a guess. `systemManaged` is for platforms that deliver
/// notifications without an app-facing permission switch.
enum R9NotificationPermission {
  granted,
  notGranted,
  systemManaged,
  unsupported,
}

/// Action IDs for notification action buttons.
///
/// R9.1 §20.1: Open, Mark Complete and Snooze. A reminder that belongs to one
/// occurrence of a series carries that occurrence, so Mark Complete can write
/// that instance instead of guessing the series.
class NotificationActions {
  static const String markComplete = 'mark_complete';
  static const String snooze = 'snooze';
}

/// What a notification represents.
///
/// A [series] notification is one reminder rule delivered for one occurrence.
/// A [snooze] notification is the user's one-hour re-delivery of an occurrence
/// that already fired; it has its own slot and lifecycle and must never share
/// an OS id with the series notification.
enum NotificationKind { series, snooze }

/// The payload baked into every scheduled notification.
///
/// Version 2 is JSON and always carries `fireAt`. `pendingNotificationRequests`
/// does not return the scheduled date, so without `fireAt` a reconciler cannot
/// tell whether the same occurrence's time changed. Version 1 (the historical
/// `parentType:parentId:reminderId[:occurrenceId]` string) is still parsed so
/// old notifications can be identified and cancelled — never treated as a
/// current desired notification.
final class NotificationPayload {
  const NotificationPayload({
    required this.parentType,
    required this.parentId,
    this.reminderId,
    this.occurrenceId,
    this.kind = NotificationKind.series,
    this.fireAt,
    this.version = 2,
  });

  final String parentType;
  final int parentId;
  final int? reminderId;
  final String? occurrenceId;
  final NotificationKind kind;
  final DateTime? fireAt;
  final int version;

  bool get isLegacy => version < 2;

  static NotificationPayload? tryParse(String raw) {
    final text = raw.trim();
    if (text.startsWith('{')) {
      try {
        final decoded = _jsonDecode(text);
        if (decoded is! Map<String, dynamic>) return null;
        if (decoded['v'] != 2) return null;
        final parentType = decoded['t'];
        final parentId = decoded['pid'];
        final reminderId = decoded['rid'];
        final fireAtMs = decoded['fireAt'];
        if (parentType is! String || parentId is! int) return null;
        if (reminderId is! int || fireAtMs is! int) return null;
        return NotificationPayload(
          parentType: parentType,
          parentId: parentId,
          reminderId: reminderId,
          occurrenceId: decoded['oid'] as String?,
          kind: decoded['kind'] == 'snooze'
              ? NotificationKind.snooze
              : NotificationKind.series,
          fireAt: DateTime.fromMillisecondsSinceEpoch(fireAtMs),
        );
      } catch (_) {
        return null;
      }
    }
    // Historical payload: 'parentType:parentId[:reminderId[:occurrenceId]]'.
    final parts = text.split(':');
    if (parts.length < 2) return null;
    final parentId = int.tryParse(parts[1]);
    if (parentId == null) return null;
    final reminderId = parts.length > 2 ? int.tryParse(parts[2]) : null;
    final occurrenceId = parts.length > 3 && parts[3].isNotEmpty
        ? parts.sublist(3).join(':')
        : null;
    return NotificationPayload(
      parentType: parts[0],
      parentId: parentId,
      reminderId: reminderId,
      occurrenceId: occurrenceId,
      version: 1,
    );
  }

  static Object? _jsonDecode(String text) {
    // Imported lazily through dart:convert at call sites would add a second
    // import; keep the payload self-contained.
    return jsonDecode(text);
  }

  String encode() {
    if (version < 2 || fireAt == null || reminderId == null) {
      final base = reminderId == null
          ? '$parentType:$parentId'
          : '$parentType:$parentId:$reminderId';
      if (occurrenceId == null || occurrenceId!.isEmpty) return base;
      return '$base:$occurrenceId';
    }
    return _encoder.convert(<String, Object?>{
      'v': 2,
      'kind': kind == NotificationKind.snooze ? 'snooze' : 'series',
      't': parentType,
      'pid': parentId,
      'rid': reminderId,
      'oid': occurrenceId,
      'fireAt': fireAt!.millisecondsSinceEpoch,
    });
  }

  static const _encoder = JsonEncoder();
}

/// A notification the reconciler wants the platform to hold.
final class ScheduledNotification {
  const ScheduledNotification({
    required this.id,
    required this.fireAt,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final DateTime fireAt;
  final String title;
  final String body;
  final NotificationPayload payload;
}

/// What the platform actually reports as still pending.
final class PendingNotification {
  const PendingNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;

  /// Null when the plugin reports no payload at all. `rawPayload` keeps the
  /// original text so callers can distinguish "no payload" from an
  /// unrecognised one.
  final NotificationPayload? payload;
}

/// The OS scheduling surface the reconciler diffs against.
///
/// The real implementation is [NotificationService]; tests use a stateful
/// in-memory fake that can deliver, restart, and fail on demand. Nothing below
/// assumes that a `schedule` call means the notification will actually fire —
/// only [pendingNotifications] (or the absence of an error) is evidence.
abstract interface class NotificationGateway {
  /// False on platforms this build cannot schedule local notifications on
  /// (Windows stub, Linux, Web). A false value must suppress all scheduling
  /// and be reported honestly to the user.
  bool get supportsScheduling;

  /// How many reminder notifications this backend can hold at once. 0 means
  /// "cannot schedule". Capacity is a property of the delivery backend, not of
  /// the process host, so an alternate/fake gateway declares its own value.
  int get notificationBudget;

  /// What the OS currently says about notification permission. The reconciler
  /// must not claim to have scheduled reminders while delivery is denied.
  Future<R9NotificationPermission> notificationPermission();

  /// The notifications the OS still holds for this app. The source of truth
  /// for reconciliation; never derived from in-memory bookkeeping.
  Future<List<PendingNotification>> pendingNotifications();

  /// Replaces or creates the notification with [ScheduledNotification.id].
  Future<void> scheduleNotification(ScheduledNotification notification);

  /// Cancels one notification by OS id. Must not throw for unknown ids.
  Future<void> cancel(int id);

  /// Legacy scheduling entry point kept for the write-driven seam; the
  /// reconciler schedules through [scheduleNotification].
  Future<void> scheduleFromReminder(
    Reminder reminder, {
    required String eventReminderTitle,
    required String todoReminderTitle,
    required String eventReminderBody,
    required String todoReminderBody,
    String? occurrenceId,
  });

  /// Schedules a Snooze re-delivery. Snooze has its own slot and payload.
  Future<void> snooze({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  });
}

/// Stable slot IDs — deterministic across restarts and independent of the
/// occurrence string (a raw hash would collide silently).
///
/// [kMaxSeriesSlotsPerReminder] occurrences per reminder rule, plus one slot
/// reserved for that rule's Snooze.
const int kMaxSeriesSlotsPerReminder = 16;
const int kReminderSlotStride = kMaxSeriesSlotsPerReminder + 1;

/// Largest reminder id whose slots still fit the platform's signed 32-bit
/// notification id (Android rejects anything above 2^31 − 1).
const int kMaxReminderId =
    (0x7FFFFFFF - kMaxSeriesSlotsPerReminder) ~/ kReminderSlotStride;

int seriesSlotId(int reminderId, int rank) {
  if (reminderId <= 0 || reminderId > kMaxReminderId) {
    throw ArgumentError.value(reminderId, 'reminderId', 'out of slot range');
  }
  if (rank < 0 || rank >= kMaxSeriesSlotsPerReminder) {
    throw ArgumentError.value(rank, 'rank', 'out of slot range');
  }
  return reminderId * kReminderSlotStride + rank;
}

int snoozeSlotId(int reminderId) {
  if (reminderId <= 0 || reminderId > kMaxReminderId) {
    throw ArgumentError.value(reminderId, 'reminderId', 'out of slot range');
  }
  return reminderId * kReminderSlotStride + kMaxSeriesSlotsPerReminder;
}
