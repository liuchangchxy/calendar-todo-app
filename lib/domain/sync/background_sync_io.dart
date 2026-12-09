import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:dayspark/core/utils/platform_target.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/data/local/database/connect_flutter.dart';

import 'background_sync.dart';
import 'sync_api_client.dart';
import 'sync_config.dart';

/// Native-mobile scheduler; every other TargetPlatform keeps the no-op.
///
/// This file imports `workmanager` (which imports `dart:io`), so it is only
/// reached through the conditional import in `background_sync_platform.dart`.
BackgroundSyncScheduler createPlatformBackgroundSyncScheduler() {
  if (!isNativeMobile) return const NoopBackgroundSyncScheduler();
  return WorkManagerBackgroundSyncScheduler();
}

/// Production wake-up: the same gates and skill as the app, minus Riverpod.
BackgroundSyncRunner createProductionBackgroundSyncRunner() {
  return BackgroundSyncRunner(
    loadPreferences: SharedPreferences.getInstance,
    tokenStore: const SecureSyncTokenStore(),
    openDatabase: () => AppDatabase.forExecutor(openFlutterDatabase()),
    apiFactory:
        ({required baseUrl, required deviceId, required tokens}) {
          final client = AuthSyncApiClient(
            transport: DioSyncTransport(baseUrl: baseUrl),
            tokens: tokens,
            deviceId: deviceId,
          );
          return (api: client, attachments: client);
        },
  );
}

/// Entry point the OS resolves from the persisted callback handle. It must be
/// top-level and carry `vm:entry-point` so the tree shaker keeps it.
///
/// Returning false asks WorkManager to retry; returning true (including every
/// deliberate gate skip) marks the wake-up complete.
@pragma('vm:entry-point')
void backgroundSyncCallbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != kBackgroundSyncUniqueName &&
        taskName != kBackgroundSyncTaskName) {
      // Workmanager may invoke the same dispatcher for other tasks.
      return true;
    }
    final outcome = await createProductionBackgroundSyncRunner().run();
    return outcome != BackgroundSyncOutcome.failed;
  });
}

class WorkManagerBackgroundSyncScheduler implements BackgroundSyncScheduler {
  WorkManagerBackgroundSyncScheduler({Workmanager? workmanager})
    : _workmanager = workmanager ?? Workmanager();

  final Workmanager _workmanager;
  Future<void>? _initialization;

  @override
  Future<void> initialize() {
    final pending = _initialization;
    if (pending != null) return pending;
    final future = _workmanager.initialize(backgroundSyncCallbackDispatcher);
    _initialization = future;
    // A failed initialize must not poison every later attempt.
    future.catchError((Object error) {
      debugPrint('background sync: workmanager initialize failed: $error');
      _initialization = null;
    });
    return future;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    await initialize();
    if (enabled) {
      await _workmanager.registerPeriodicTask(
        kBackgroundSyncUniqueName,
        kBackgroundSyncTaskName,
        frequency: kBackgroundSyncFrequency,
        // iOS ignores `frequency` here and uses this as the BGAppRefresh
        // earliest-begin date; Android applies it before the first run.
        initialDelay: kBackgroundSyncFrequency,
        constraints: Constraints(networkType: NetworkType.connected),
        // Repeated registration with the same unique name keeps the one
        // pending task instead of stacking another.
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } else {
      await _workmanager.cancelByUniqueName(kBackgroundSyncUniqueName);
    }
  }

  @override
  Future<bool> isRegistered() async {
    try {
      return await _workmanager.isScheduledByUniqueName(
        kBackgroundSyncUniqueName,
      );
    } catch (error) {
      debugPrint('background sync: isScheduled failed: $error');
      return false;
    }
  }
}
