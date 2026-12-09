import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/services/attachment_service.dart';

import 'sync_api_client.dart';
import 'sync_config.dart';
import 'sync_engine.dart';

/// OS task identifiers. iOS registers this exact string in `Info.plist`
/// (`BGTaskSchedulerPermittedIdentifiers`) and `AppDelegate.swift`; the
/// scheduler below submits the same one. Keep the three in sync — the
/// platform-config guard test pins them together.
const String kBackgroundSyncUniqueName = 'com.dayspark.app.backgroundSync';

/// Android's WorkManager `taskName`. iOS ignores it and reports the unique
/// name to the background isolate instead, so the callback accepts both.
const String kBackgroundSyncTaskName = 'daysparkBackgroundSync';

/// Best-effort cadence: WorkManager's minimum is 15 minutes; iOS treats it
/// as the earliest begin date and decides the real cadence itself.
const Duration kBackgroundSyncFrequency = Duration(minutes: 15);

/// The same pref `FeatureFlag.sync` writes (`feature_<name>`). The background
/// isolate has no provider container, so it reads the persisted flag directly.
const String kBackgroundSyncFeatureFlagKey = 'feature_sync';

/// Result of one background wake-up. Anything other than [completed] and
/// [failed] is a deliberate no-op: those paths must not touch the network.
enum BackgroundSyncOutcome {
  completed,

  /// No server URL has ever been configured.
  skippedNotConfigured,

  /// No refresh token: logged out, or the credential was cleared.
  skippedSignedOut,

  /// The user turned sync off (logout does this).
  skippedDisabled,

  /// A round started and did not finish cleanly. The OS may retry.
  failed,
}

/// A record bundle for one background round. [attachments] is the same
/// client when it implements the binary attachment channel; tests pass null
/// so a runner test never needs a real file system.
typedef BackgroundSyncApiBundle = ({
  SyncApiClient api,
  AttachmentApi? attachments,
});

typedef BackgroundSyncApiFactory =
    BackgroundSyncApiBundle Function({
      required String baseUrl,
      required String deviceId,
      required SyncTokenStore tokens,
    });

/// Platform background-task registration. Implementations must be safe to
/// call repeatedly: registering twice keeps one pending task, cancelling
/// twice is a no-op.
abstract class BackgroundSyncScheduler {
  Future<void> initialize();

  Future<void> setEnabled(bool enabled);

  /// Whether the OS currently holds the task. Diagnostics only — the
  /// engine never gates a round on it.
  Future<bool> isRegistered();
}

/// Desktop/web: the app is either always available or has no background
/// execution at all, so foreground resume sync remains the only path.
class NoopBackgroundSyncScheduler implements BackgroundSyncScheduler {
  const NoopBackgroundSyncScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setEnabled(bool enabled) async {}

  @override
  Future<bool> isRegistered() async => false;
}

/// Serializes enable/disable transitions and collapses repeats.
///
/// The runtime provider rebuilds whenever settings, login or flags change;
/// without this memo each rebuild would re-submit a periodic request. A
/// failed transition is not remembered, so the next reconciliation retries.
class BackgroundSyncRegistration {
  BackgroundSyncRegistration(this._scheduler);

  final BackgroundSyncScheduler _scheduler;
  bool? _applied;
  Future<void> _tail = Future<void>.value();

  /// The last state the scheduler accepted; null until the first success.
  bool? get applied => _applied;

  Future<void> setEnabled(bool enabled) {
    final next = _tail.then((_) async {
      if (_applied == enabled) return;
      await _scheduler.setEnabled(enabled);
      _applied = enabled;
    });
    // Keep the chain alive after a failure; the caller still sees the error.
    _tail = next.catchError((Object error) {
      debugPrint('background sync: scheduler update failed: $error');
    });
    return next;
  }

  /// Test/diagnostic seam.
  Future<bool> isRegistered() => _scheduler.isRegistered();
}

/// One background wake-up, independent of Riverpod and widget lifetime.
///
/// Every dependency is injected so the production path (WorkManager / BGTask
/// isolate) and the test path differ only in construction. The gates run
/// before any database or network object is created: a signed-out or
/// unconfigured device must not open a socket in the background.
class BackgroundSyncRunner {
  BackgroundSyncRunner({
    required Future<SharedPreferences> Function() loadPreferences,
    required SyncTokenStore tokenStore,
    required AppDatabase Function() openDatabase,
    required BackgroundSyncApiFactory apiFactory,
    this.roundBudget = const Duration(seconds: 25),
  }) : _loadPreferences = loadPreferences,
       _tokenStore = tokenStore,
       _openDatabase = openDatabase,
       _apiFactory = apiFactory;

  final Future<SharedPreferences> Function() _loadPreferences;
  final SyncTokenStore _tokenStore;
  final AppDatabase Function() _openDatabase;
  final BackgroundSyncApiFactory _apiFactory;

  /// iOS gives a refresh task roughly 30 seconds. Stop short of that and let
  /// the OS try again rather than being killed mid-write.
  final Duration roundBudget;

  Future<BackgroundSyncOutcome> run() async {
    SharedPreferences prefs;
    try {
      prefs = await _loadPreferences();
    } catch (error) {
      debugPrint('background sync: prefs unavailable: $error');
      return BackgroundSyncOutcome.failed;
    }

    final config = await PrefsSyncConfigStore(prefs).load();
    if (config == null) return BackgroundSyncOutcome.skippedNotConfigured;

    if (!await _isConfigured()) return BackgroundSyncOutcome.skippedSignedOut;

    if (!(prefs.getBool(kBackgroundSyncFeatureFlagKey) ?? false)) {
      return BackgroundSyncOutcome.skippedDisabled;
    }

    final identity = prefs.getString('last_sync_identity');
    final deviceId = await loadOrCreateDeviceId(
      prefs,
      accountIdentity: identity,
    );
    final bundle = _apiFactory(
      baseUrl: config.baseUrl,
      deviceId: deviceId,
      tokens: _tokenStore,
    );

    AppDatabase? db;
    SyncEngine? engine;
    try {
      db = _openDatabase();
      engine = SyncEngine(
        db: db,
        api: bundle.api,
        cursorStore: PrefsSyncCursorStore(prefs),
        tokenStore: _tokenStore,
        snapshots: PrefsSyncSnapshotStore(prefs),
        deviceId: deviceId,
        beforeRound: bundle.attachments == null
            ? null
            : () => AttachmentService(
                db: db!,
                api: bundle.attachments!,
              ).uploadPending(),
      );
      await engine.start().timeout(roundBudget);
      if (!engine.isRunning) {
        // Tokens vanished between the gate and start() (logout race).
        return BackgroundSyncOutcome.skippedSignedOut;
      }
      final status = await _settled(engine);
      if (status.phase == SyncPhase.idle &&
          status.lastError == null &&
          status.lastSyncAt != null) {
        return BackgroundSyncOutcome.completed;
      }
      debugPrint(
        'background sync: round failed (${status.phase.name}): '
        '${status.lastError}',
      );
      return BackgroundSyncOutcome.failed;
    } on TimeoutException {
      debugPrint('background sync: round budget ${roundBudget.inSeconds}s spent');
      return BackgroundSyncOutcome.failed;
    } catch (error) {
      debugPrint('background sync: round failed: $error');
      return BackgroundSyncOutcome.failed;
    } finally {
      try {
        await engine?.stop();
      } catch (_) {}
      try {
        // A timed-out round may still hold a query; never hang the OS task.
        await db?.close().timeout(const Duration(seconds: 5));
      } catch (_) {}
    }
  }

  Future<bool> _isConfigured() async {
    try {
      return await _tokenStore.isConfigured();
    } catch (error) {
      // Secure storage unavailable = treat as signed out, not as a crash.
      debugPrint('background sync: token store unavailable: $error');
      return false;
    }
  }

  /// start() awaits a round, but the outbox listener can coalesce a
  /// follow-up behind it (an op enqueued mid-round). Give that follow-up a
  /// short settle window instead of reporting "failed" mid-flight.
  Future<SyncStatus> _settled(SyncEngine engine) async {
    if (engine.status.phase == SyncPhase.idle ||
        engine.status.phase == SyncPhase.error) {
      return engine.status;
    }
    try {
      return await engine.statusStream
          .firstWhere(
            (status) =>
                status.phase == SyncPhase.idle ||
                status.phase == SyncPhase.error,
          )
          .timeout(const Duration(seconds: 5));
    } on TimeoutException {
      return engine.status;
    }
  }
}
