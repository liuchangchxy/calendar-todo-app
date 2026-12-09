import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:home_widget/home_widget.dart';

import 'l10n/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/platform_target.dart';
import 'core/utils/platform_scroll_behavior.dart';
import 'domain/providers/home_widget_provider.dart';
import 'domain/providers/database_provider.dart';
import 'domain/providers/record_bus_provider.dart';
import 'domain/providers/background_sync_provider.dart';
import 'domain/providers/sync_client_provider.dart'
    show deviceRegistrationProvider, syncRuntimeProvider;
import 'domain/providers/theme_provider.dart'
    show themeModeProvider, themeColorProvider;
import 'domain/providers/locale_provider.dart';
import 'infrastructure/platform/alarm_service.dart';
import 'infrastructure/platform/home_widget_interactivity.dart';
import 'infrastructure/platform/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Must run before the first saveWidgetData: iOS/macOS widgets read
  // UserDefaults(suiteName:) — without this the host app writes to the
  // wrong defaults and widgets stay empty. home_widget supports iOS here;
  // macOS goes through the Runner method-channel shim.
  if (isIOS || isMacOS) {
    try {
      await HomeWidget.setAppGroupId('group.com.dayspark.app');
    } catch (e) {
      debugPrint('home_widget: setAppGroupId error: $e');
    }
  }
  // Widget-button taps reach Dart through the interactivity callback
  // (T3 wires native buttons to `dayspark://` URIs). Only Android/iOS have
  // a supported home_widget implementation.
  if (supportsHomeWidget) {
    try {
      await HomeWidget.registerInteractivityCallback(
        widgetInteractivityCallback,
      );
    } catch (e) {
      debugPrint('home_widget: registerInteractivityCallback error: $e');
    }
  }
  // tz database + local location must be ready before any reminder can
  // schedule (initializeDatabase resets tz.local to UTC if run later).
  await NotificationService.ensureTimeZoneInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Unhandled error: $error\n$stack');
    return true;
  };

  final container = ProviderContainer();
  final database = container.read(databaseShutdownProvider);
  late final AppLifecycleListener exitListener;
  exitListener = AppLifecycleListener(
    onExitRequested: () async {
      // Stop every provider before closing: no new queries can start, and the
      // awaited close lets the database isolate finish sqlite3_close_v2 (and
      // its FFI callbacks) before the process exits.
      container.dispose();
      await database.close();
      exitListener.dispose();
      return AppExitResponse.exit;
    },
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const DaySparkApp()),
  );
  // The plugin's restore pass is O(saved alarms) platform round-trips
  // (0.64-0.80 s with 12). Schedulers await the same future, so starting it
  // after the first frame removes the startup stall without dropping alarms.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(AlarmService.init());
  });
}

class DaySparkApp extends ConsumerWidget {
  const DaySparkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One-shot read: starts the write-driven widget refresh listener for
    // the app's lifetime (provider instance is cached by the container).
    ref.read(homeWidgetAutoRefreshProvider);
    // Same lifetime, same driver: the record bus reconciles reminder
    // notifications against each committed write (cold-start sweep included).
    ref.read(reminderReconcilerProvider);
    // Sync engine (outbox drain + SSE + connectivity triggers); no-op
    // until a server base URL and tokens are configured.
    ref.read(syncRuntimeProvider);
    // OS background sync registration (WorkManager / BGAppRefreshTask);
    // arms only while signed in with sync enabled and cancels on logout.
    // Watched, not read: a non-disposed provider only recomputes on gate
    // changes while it has a listener.
    ref.watch(backgroundSyncRuntimeProvider);
    // Device registration rides the same lifetime: reports this install once
    // it is logged in, so the account's device list is populated even for
    // installs that signed in before this feature existed.
    ref.watch(deviceRegistrationProvider);
    final themeMode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeColorProvider);
    final locale = ref.watch(localeProvider);
    return ScrollConfiguration(
      behavior: AppScrollBehavior(),
      // Escape is not bound app-wide: a page that has unsaved work owns its
      // own escape handling, so the key cannot pop a form past its discard
      // confirmation.
      child: MaterialApp.router(
        title: 'DaySpark',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(accent: accent.light),
        darkTheme: AppTheme.dark(accent: accent.dark),
        themeMode: themeMode,
        locale: locale,
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
