import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/providers/alarm_provider.dart';
import '../../../../infrastructure/platform/alarm_service.dart';
import '../../../../infrastructure/platform/notification_service.dart';
import '../../primitives.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// Android 12+ exact-alarm gate. A fallback row only appears when it is off;
/// the manifest normally grants it up front.
final r9CanScheduleExactProvider = FutureProvider.autoDispose<bool>(
  (ref) => NotificationService().canScheduleExactAlarms(),
);

/// The real system authorization, re-read on resume so a change made in
/// System Settings is reflected when the user comes back.
final r9NotificationPermissionProvider =
    FutureProvider.autoDispose<R9NotificationPermission>(
      (ref) => NotificationService().notificationPermission(),
    );

/// Settings · 通知. Only the capability the platform actually exposes: the
/// system-alarm switch on Android/iOS, the permission prompt on Apple
/// platforms, and the exact-alarm gate on Android.
class R9NotificationSettings extends ConsumerStatefulWidget {
  const R9NotificationSettings({super.key});

  @override
  ConsumerState<R9NotificationSettings> createState() =>
      _R9NotificationSettingsState();
}

class _R9NotificationSettingsState extends ConsumerState<R9NotificationSettings>
    with WidgetsBindingObserver {
  bool? _alarm;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      final enabled = await AlarmService.isEnabled();
      if (mounted && _alarm == null) {
        setState(() => _alarm = enabled);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may have changed the permission in System Settings while the
    // app was in the background; the page must not keep showing the old answer.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(r9NotificationPermissionProvider);
      ref.invalidate(r9CanScheduleExactProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final platform = defaultTargetPlatform;
    // The platform's real ability to deliver, not a generic "not web" test.
    // Windows (this build's stub) and Linux cannot schedule at all, and the
    // page must not promise otherwise.
    final available = NotificationService().supportsScheduling;
    final showsAlarm =
        available &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
    final showsApplePermission =
        available &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);
    final showsExactAlarm = available && platform == TargetPlatform.android;
    final permission = ref.watch(r9NotificationPermissionProvider).valueOrNull;
    final permissionLabel = switch (permission) {
      R9NotificationPermission.granted => s.permissionGranted,
      R9NotificationPermission.notGranted => s.permissionNotGranted,
      R9NotificationPermission.systemManaged => s.permissionSystemManaged,
      R9NotificationPermission.unsupported => s.permissionUnsupported,
      null => s.permissionNotAsked,
    };

    return R9SettingsScroll(
      children: [
        R9SettingsHeader(
          title: s.notificationsTitle,
          intro: s.notificationsIntro,
        ),
        R9SectionHead(label: s.platformCapability),
        R9SettingsCard(
          children: [
            R9Field(
              label: s.platformCapability,
              value: available
                  ? s.notificationsAvailable
                  : s.notificationsUnsupported,
              mutedValue: true,
            ),
            R9Field(
              label: s.permissionLabel,
              value: permissionLabel,
              mutedValue: true,
            ),
          ],
        ),
        if (showsApplePermission)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: R9Button(
                label: s.requestPermission,
                onPressed: _requestPermission,
              ),
            ),
          ),
        // `settings.js notify()` has two sections: the platform capability and
        // the reminder note. The alarm switch only exists where the platform
        // can actually ring one; elsewhere the section would be a heading over
        // a single truncated sentence, so it folds into the note below.
        if (showsAlarm) ...[
          R9SectionHead(label: s.systemAlarm),
          R9SettingsCard(
            children: [
              R9SettingsToggleRow(
                label: s.systemAlarm,
                description: s.systemAlarmDesc,
                value: _alarm ?? false,
                divider: showsExactAlarm,
                onChanged: _toggleAlarm,
              ),
              if (showsExactAlarm) _exactAlarmRow(context),
            ],
          ),
        ],
        R9SectionHead(label: s.remindersSection),
        R9SettingsNote(s.remindersNote),
        if (!showsAlarm) R9SettingsNote(s.notificationsPlatformDefault),
        R9SettingsNote(s.notificationsPermissionNote),
      ],
    );
  }

  Widget _exactAlarmRow(BuildContext context) {
    final s = context.r9s;
    final canExact = ref.watch(r9CanScheduleExactProvider).valueOrNull;
    if (canExact != false) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.exactAlarmDesc,
              style: R9Type.meta.copyWith(color: context.r9.muted),
            ),
          ),
          const SizedBox(width: 10),
          R9Button(
            label: s.exactAlarmTitle,
            small: true,
            onPressed: () async {
              await NotificationService().requestExactAlarmsPermission();
              ref.invalidate(r9CanScheduleExactProvider);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _requestPermission() async {
    final s = context.r9s;
    await NotificationService().requestPermission();
    if (!mounted) return;
    // Re-read the system answer instead of assuming the prompt said yes.
    ref.invalidate(r9NotificationPermissionProvider);
    r9Toast(context, s.permissionAsked);
  }

  Future<void> _toggleAlarm(bool enabled) async {
    final s = context.r9s;
    final previous = _alarm ?? false;
    setState(() => _alarm = enabled);
    try {
      await ref.read(alarmToggleProvider)(enabled);
    } catch (error) {
      debugPrint('settings: alarm toggle failed: $error');
      if (!mounted) return;
      setState(() => _alarm = previous);
      r9Toast(context, s.error);
    }
  }
}
