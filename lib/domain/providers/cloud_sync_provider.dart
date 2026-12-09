import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/domain/providers/account_provider.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/sync_client_provider.dart';
import 'package:dayspark/domain/sync/cloud/cloud_sync_backend.dart';
import 'package:dayspark/domain/sync/cloud/cloud_sync_engine.dart';
import 'package:dayspark/domain/sync/cloud/cloud_sync_settings.dart';
import 'package:dayspark/domain/sync/cloud/cloud_webdav_config.dart';
import 'package:dayspark/domain/sync/cloud/webdav_backend.dart';
import 'package:dayspark/domain/sync/sync_config.dart';
import 'package:dayspark/domain/sync/sync_engine.dart';
import 'package:dayspark/domain/sync/sync_outbox.dart';

/// Builds the transport for a WebDAV destination.
///
/// A provider rather than a direct constructor so widget tests can swap the
/// network for an in-memory drive without changing what the screen does.
typedef CloudSyncBackendFactory = CloudSyncBackend Function(
  CloudWebDavConfig config,
);

final cloudSyncBackendFactoryProvider = Provider<CloudSyncBackendFactory>((
  ref,
) {
  return (config) => WebDavBackend(
    baseUrl: config.baseUrl,
    documentPath: config.documentPath,
    username: config.username,
    password: config.password,
  );
});

final cloudWebDavConfigProvider = FutureProvider<CloudWebDavConfig?>((
  ref,
) async {
  final settings = await ref.watch(syncSettingsProvider.future);
  return PrefsCloudWebDavConfigStore(settings.prefs).load();
});

/// The cloud-drive engine for the active source. Null while another source
/// is selected, or until a complete WebDAV destination is configured.
///
/// Only WebDAV can be built today: the six hosted drives need a client ID
/// registered under the account holder's developer account (see
/// docs/cloud-sync-providers.md).
final cloudSyncEngineProvider = Provider<CloudSyncEngine?>((ref) {
  final settings = ref.watch(syncSettingsProvider).valueOrNull;
  if (settings == null || settings.source != CloudSyncSource.webdav) {
    return null;
  }
  final config = ref.watch(cloudWebDavConfigProvider).valueOrNull;
  if (config == null || !config.isComplete) return null;

  final engine = CloudSyncEngine(
    db: ref.watch(databaseProvider),
    backend: ref.watch(cloudSyncBackendFactoryProvider)(config),
    snapshots: PrefsSyncSnapshotStore(settings.prefs),
    stateStore: PrefsCloudSyncStateStore(settings.prefs),
  );
  unawaited(engine.start());

  var wasOffline = false;
  final connSub = Connectivity().onConnectivityChanged.listen(
    (results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online && wasOffline) unawaited(engine.requestRound());
      wasOffline = !online;
    },
    onError: (Object e) => debugPrint('cloud sync: connectivity error: $e'),
  );
  ref.onDispose(() async {
    await connSub.cancel();
    await engine.stop();
  });
  return engine;
});

class CloudSyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() {
    final engine = ref.watch(cloudSyncEngineProvider);
    if (engine == null) return const SyncStatus();
    final sub = engine.statusStream.listen((next) => state = next);
    ref.onDispose(sub.cancel);
    return engine.status;
  }
}

final cloudSyncStatusProvider =
    NotifierProvider<CloudSyncStatusNotifier, SyncStatus>(
      CloudSyncStatusNotifier.new,
    );

/// The one status the top bar, Me and Account read, regardless of which
/// transport is active.
final activeSyncStatusProvider = Provider<SyncStatus>((ref) {
  final settings = ref.watch(syncSettingsProvider).valueOrNull;
  if (settings?.source == CloudSyncSource.webdav) {
    return ref.watch(cloudSyncStatusProvider);
  }
  return ref.watch(syncStatusProvider);
});

/// Whether the active transport is ready to run: a signed-in server session
/// or a complete WebDAV destination. The R9 sync state uses this instead of
/// "logged in", because a drive has no account.
final syncConfiguredProvider = Provider<bool>((ref) {
  final settings = ref.watch(syncSettingsProvider).valueOrNull;
  if (settings == null) return false;
  if (settings.source == CloudSyncSource.webdav) {
    return ref.watch(cloudWebDavConfigProvider).valueOrNull?.isComplete ??
        false;
  }
  return ref.watch(accountAuthProvider).valueOrNull?.email != null;
});

class CloudSyncController {
  CloudSyncController(this._ref);

  final Ref _ref;

  /// Switching sources migrates: cursor, diff-base snapshots and the
  /// document validator are dropped, then every local row is re-queued so
  /// the new destination receives the full dataset. The rows themselves
  /// stay — this is a migration, not a reset.
  Future<void> selectSource(CloudSyncSource next) async {
    final settings = await _ref.read(syncSettingsProvider.future);
    final switched = await CloudSourceSwitch(
      sources: PrefsCloudSyncSourceStore(settings.prefs),
      stateStore: PrefsCloudSyncStateStore(settings.prefs),
      cursorStore: PrefsSyncCursorStore(settings.prefs),
      snapshots: PrefsSyncSnapshotStore(settings.prefs),
    ).switchTo(next);
    if (!switched) return;
    await SyncOutbox.enqueueFullSnapshot(_ref.read(databaseProvider));
    _ref.invalidate(syncSettingsProvider);
    await _ref.read(syncSettingsProvider.future);
    // Both engines are built from the source read above; rebuild them now
    // rather than waiting for an unrelated provider invalidation.
    _ref.invalidate(syncEngineProvider);
  }

  Future<void> saveWebDav(CloudWebDavConfig config) async {
    final settings = await _ref.read(syncSettingsProvider.future);
    await PrefsCloudWebDavConfigStore(settings.prefs).save(config);
    _ref.invalidate(cloudWebDavConfigProvider);
    // Wait for the new config so a "Sync now" that follows can build the
    // engine immediately instead of reading a loading provider as null.
    await _ref.read(cloudWebDavConfigProvider.future);
    _ref.invalidate(cloudSyncEngineProvider);
  }

  Future<bool> syncNow() async {
    final engine = _ref.read(cloudSyncEngineProvider);
    if (engine == null) return false;
    return engine.syncNow();
  }
}

final cloudSyncControllerProvider = Provider<CloudSyncController>(
  CloudSyncController.new,
);
