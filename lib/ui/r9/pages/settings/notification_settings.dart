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

/// Settings · 通知. Only the capability the platform actually exposes: the
/// system-alarm switch on Android/iOS, the permission prompt on Apple
/// platforms, and the exact-alarm gate on Android.
class R9NotificationSettings extends ConsumerStatefulWidget {
  const R9NotificationSettings({super.key});

  @override
  ConsumerState<R9NotificationSettings> createState() =>
      _R9NotificationSettingsState();
}

class _R9NotificationSettingsState
    extends ConsumerState<R9NotificationSettings> {
  bool? _alarm;
  bool _permissionRequested = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final enabled = await AlarmService.isEnabled();
      if (mounted && _alarm == null) {
        setState(() => _alarm = enabled);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.r9s;
    final platform = defaultTargetPlatform;
    final showsAlarm =
        !kIsWeb &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
    final showsApplePermission =
        !kIsWeb &&
        (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS);
    final showsExactAlarm = !kIsWeb && platform == TargetPlatform.android;
    final supported = !kIsWeb;
    final permissionLabel = !supported
        ? s.permissionUnsupported
        : showsApplePermission
        ? (_permissionRequested ? s.permissionRequested : s.permissionNotAsked)
        : s.permissionSystemManaged;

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
              value: supported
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
        R9SectionHead(label: s.systemAlarm),
        if (showsAlarm)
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
          )
        else
          R9SettingsCard(
            children: [
              R9Field(
                label: s.systemAlarm,
                value: s.notificationsPlatformDefault,
                mutedValue: true,
              ),
            ],
          ),
        if (!showsAlarm && !kIsWeb) R9SettingsNote(s.alarmUnavailable),
        R9SectionHead(label: s.remindersSection),
        R9SettingsCard(
          children: [
            R9Field(
              label: s.remindersLabel,
              value: supported
                  ? s.notificationsAvailable
                  : s.notificationsUnsupported,
              mutedValue: true,
            ),
          ],
        ),
        R9SettingsNote(s.remindersNote),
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
    setState(() => _permissionRequested = true);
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
