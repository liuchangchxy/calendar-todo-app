import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../core/utils/platform_target.dart';
import '../../data/local/database/app_database.dart';
import 'notification_gateway.dart';

export 'notification_gateway.dart';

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

/// Schedules local notifications for event/todo reminders.
class NotificationService implements NotificationGateway {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  static bool _tzReady = false;

  /// Re-reads the device timezone. The app pins `tz.local` once at startup, but
  /// a device that travels or changes its timezone must re-plan wall-clock
  /// reminders against the new zone; a permanently pinned zone silently keeps
  /// scheduling at the old offset (G08).
  static Future<void> refreshLocalTimeZone() async {
    if (kIsWeb) return;
    tz.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('notification: timezone resolve failed: $e');
    }
    _tzReady = true;
  }

  /// Initializes the timezone database and pins tz.local to the device
  /// location. initializeDatabase resets local to UTC, so this must run once
  /// after database load and before any zonedSchedule call.
  static Future<void> ensureTimeZoneInitialized() async {
    if (_tzReady) return;
    await refreshLocalTimeZone();
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    await ensureTimeZoneInitialized();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    final iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      // §20.1: Open / Mark Complete / Snooze on iOS and macOS too, not only
      // Android. The identifiers match the action handler below.
      notificationCategories: <DarwinNotificationCategory>[
        DarwinNotificationCategory(
          'calendar_todo_reminders',
          actions: <DarwinNotificationAction>[
            DarwinNotificationAction.plain(
              NotificationActions.markComplete,
              'Mark Complete',
              options: <DarwinNotificationActionOption>{
                DarwinNotificationActionOption.foreground,
              },
            ),
            DarwinNotificationAction.plain(
              NotificationActions.snooze,
              'Snooze 1h',
            ),
          ],
        ),
      ],
    );

    const linuxSettings = LinuxInitializationSettings(
      defaultActionName: 'Open',
    );

    const windowsSettings = WindowsInitializationSettings(
      appName: 'DaySpark',
      appUserModelId: '',
      guid: '{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}',
    );

    final settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: iosSettings,
      linux: linuxSettings,
      windows: windowsSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _handleResponse,
    );

    // §20.1: a notification that launched the app is not delivered to the
    // callback above — the plugin only reports it here, and only once. Keep
    // it until the UI has attached its handlers; otherwise a cold start
    // silently drops the tap that started the app.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true &&
          launch?.notificationResponse != null) {
        _pendingLaunch = launch!.notificationResponse;
        _flushPendingLaunch();
      }
    } catch (error) {
      debugPrint('notification: launch details failed: $error');
    }

    if (isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      // Create notification channel with action support
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          'calendar_todo_reminders',
          'Reminders',
          description: 'Notifications for calendar events and todos',
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  NotificationResponse? _pendingLaunch;

  void Function(int parentId, String parentType, {String? occurrenceId})?
  _onNotificationTapped;
  void Function(
    String actionId,
    int parentId,
    String parentType,
    int? reminderId, {
    String? occurrenceId,
  })?
  _onNotificationAction;

  set onNotificationTapped(
    void Function(int parentId, String parentType, {String? occurrenceId})?
    handler,
  ) {
    _onNotificationTapped = handler;
    _flushPendingLaunch();
  }

  set onNotificationAction(
    void Function(
      String actionId,
      int parentId,
      String parentType,
      int? reminderId, {
      String? occurrenceId,
    })?
    handler,
  ) {
    _onNotificationAction = handler;
    _flushPendingLaunch();
  }

  /// Hands the launch tap to whichever handler it needs, then forgets it so a
  /// later handler swap cannot replay the same open.
  void _flushPendingLaunch() {
    final response = _pendingLaunch;
    if (response == null) return;
    final isAction =
        response.actionId == NotificationActions.markComplete ||
        response.actionId == NotificationActions.snooze;
    if (isAction
        ? _onNotificationAction == null
        : _onNotificationTapped == null) {
      return;
    }
    _pendingLaunch = null;
    _handleResponse(response);
  }

  void _handleResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null) return;

    final parsed = NotificationPayload.tryParse(payload);
    if (parsed == null) return;

    if (response.actionId == NotificationActions.markComplete) {
      _onNotificationAction?.call(
        NotificationActions.markComplete,
        parsed.parentId,
        parsed.parentType,
        parsed.reminderId,
        occurrenceId: parsed.occurrenceId,
      );
    } else if (response.actionId == NotificationActions.snooze) {
      _onNotificationAction?.call(
        NotificationActions.snooze,
        parsed.parentId,
        parsed.parentType,
        parsed.reminderId,
        occurrenceId: parsed.occurrenceId,
      );
    } else {
      _onNotificationTapped?.call(
        parsed.parentId,
        parsed.parentType,
        occurrenceId: parsed.occurrenceId,
      );
    }
  }

  /// Whether exact alarms may currently be scheduled (Android 12+ gate).
  Future<bool> canScheduleExactAlarms() async {
    if (!isAndroid) return true;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.canScheduleExactNotifications() ?? false;
  }

  /// Asks for notification permission. On macOS and iOS the ask is a single
  /// system prompt, and a user who dismissed it needs a way back to it.
  Future<void> requestPermission() async {
    if (!_initialized) await init();
    if (isIOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } else if (isMacOS) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  /// The real, current authorization answer from the platform.
  ///
  /// The settings page used to remember "this page called requestPermission()"
  /// and print that as if it were the system state. A user who denied the
  /// prompt, or enabled notifications in System Settings without visiting the
  /// app, saw a stale label. Ask the OS each time instead.
  Future<R9NotificationPermission> notificationPermission() async {
    if (!_initialized) await init();
    if (isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final enabled = await android?.areNotificationsEnabled();
      return enabled == null
          ? R9NotificationPermission.unsupported
          : enabled
          ? R9NotificationPermission.granted
          : R9NotificationPermission.notGranted;
    }
    if (isIOS) {
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options == null
          ? R9NotificationPermission.unsupported
          : options.isEnabled
          ? R9NotificationPermission.granted
          : R9NotificationPermission.notGranted;
    }
    if (isMacOS) {
      final options = await _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      return options == null
          ? R9NotificationPermission.unsupported
          : options.isEnabled
          ? R9NotificationPermission.granted
          : R9NotificationPermission.notGranted;
    }
    // Windows (this build's stub), Linux and Web cannot deliver a scheduled
    // local notification at all. Reporting `systemManaged` here would claim
    // delivery that does not exist.
    return R9NotificationPermission.unsupported;
  }

  /// Opens the system screen that grants the exact-alarm permission.
  Future<void> requestExactAlarmsPermission() async {
    if (!isAndroid) return;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestExactAlarmsPermission();
  }

  /// Schedule a reminder from the Reminders table.
  ///
  /// Kept for the write-driven seam. The reconciler schedules through
  /// [scheduleNotification], which carries a versioned payload with `fireAt`
  /// and the kind of delivery; this entry point only forwards a series slot.
  @override
  Future<void> scheduleFromReminder(
    Reminder reminder, {
    required String eventReminderTitle,
    required String todoReminderTitle,
    required String eventReminderBody,
    required String todoReminderBody,
    String? occurrenceId,
  }) async {
    if (!supportsScheduling) return;
    if (!_initialized) await init();
    final isEvent = reminder.parentType == 'event';
    await _scheduleNotification(
      id: seriesSlotId(reminder.id, 0),
      title: isEvent ? eventReminderTitle : todoReminderTitle,
      body: isEvent ? eventReminderBody : todoReminderBody,
      scheduledTime: reminder.triggerTime,
      payload: NotificationPayload(
        parentType: reminder.parentType,
        parentId: reminder.parentId,
        reminderId: reminder.id,
        occurrenceId: occurrenceId,
        kind: NotificationKind.series,
        fireAt: reminder.triggerTime,
      ).encode(),
    );
  }

  /// Cancel a scheduled notification by id.
  @override
  Future<void> cancel(int id) async {
    await _plugin.cancel(id: id);
  }

  /// Windows in this build is a pure-Dart stub and Linux has no scheduler.
  /// Neither can deliver a local notification, so they must not claim to.
  @override
  bool get supportsScheduling => !kIsWeb && (isAndroid || isIOS || isMacOS);

  @override
  int get notificationBudget =>
      supportsScheduling ? platformNotificationBudget() : 0;

  @override
  Future<List<PendingNotification>> pendingNotifications() async {
    if (!supportsScheduling) return const <PendingNotification>[];
    if (!_initialized) await init();
    final pending = await _plugin.pendingNotificationRequests();
    return <PendingNotification>[
      for (final request in pending)
        PendingNotification(
          id: request.id,
          title: request.title ?? '',
          body: request.body ?? '',
          payload: request.payload == null
              ? null
              : NotificationPayload.tryParse(request.payload!),
        ),
    ];
  }

  @override
  Future<void> scheduleNotification(ScheduledNotification notification) async {
    if (!supportsScheduling) return;
    if (!_initialized) await init();
    await _scheduleNotification(
      id: notification.id,
      title: notification.title,
      body: notification.body,
      scheduledTime: notification.fireAt,
      payload: notification.payload.encode(),
    );
  }

  /// Reschedule a simple reminder notification at a future time.
  @override
  Future<void> snooze({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    if (!supportsScheduling) return;
    if (!_initialized) await init();
    final details = _notificationDetails(withActions: true);

    final tzDateTime = tz.TZDateTime.from(scheduledTime, tz.local);
    if (tzDateTime.isBefore(tz.TZDateTime.now(tz.local))) return;
    // Snooze owns a separate slot (snoozeSlotId), so it cannot overwrite the
    // series occurrence and a later reconcile cannot overwrite it.
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tzDateTime,
      notificationDetails: details,
      androidScheduleMode: await _scheduleMode(),
      title: title,
      body: body,
      payload: payload,
    );
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final canExact = await canScheduleExactAlarms();
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// One detail set for both first delivery and Snooze. Snooze used to omit
  /// Android's action buttons, so a snoozed reminder could no longer be
  /// completed or snoozed again.
  NotificationDetails _notificationDetails({required bool withActions}) {
    final androidDetails = AndroidNotificationDetails(
      'calendar_todo_reminders',
      'Reminders',
      channelDescription: 'Notifications for calendar events and todos',
      importance: Importance.high,
      priority: Priority.high,
      actions: withActions
          ? <AndroidNotificationAction>[
              const AndroidNotificationAction(
                NotificationActions.markComplete,
                'Mark Complete',
                showsUserInterface: true,
              ),
              const AndroidNotificationAction(
                NotificationActions.snooze,
                'Snooze 1h',
                showsUserInterface: true,
              ),
            ]
          : null,
    );
    const iosDetails = DarwinNotificationDetails(
      interruptionLevel: InterruptionLevel.timeSensitive,
      categoryIdentifier: 'calendar_todo_reminders',
    );
    const windowsDetails = WindowsNotificationDetails(
      actions: [
        WindowsAction(content: 'Mark Complete', arguments: 'mark_complete'),
        WindowsAction(content: 'Snooze 1h', arguments: 'snooze'),
      ],
    );
    return NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
      macOS: iosDetails,
      windows: windowsDetails,
    );
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    String? payload,
  }) async {
    final details = _notificationDetails(withActions: true);

    final tzDateTime = tz.TZDateTime.from(scheduledTime, tz.local);
    if (tzDateTime.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tzDateTime,
      notificationDetails: details,
      androidScheduleMode: await _scheduleMode(),
      title: title,
      body: body,
      payload: payload,
    );
  }
}
