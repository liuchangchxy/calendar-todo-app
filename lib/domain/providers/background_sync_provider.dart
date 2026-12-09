import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dayspark/domain/providers/account_provider.dart';
import 'package:dayspark/domain/providers/feature_flags_provider.dart';
import 'package:dayspark/domain/sync/background_sync.dart';
import 'package:dayspark/domain/sync/background_sync_platform.dart';

import 'sync_client_provider.dart';

final backgroundSyncSchedulerProvider = Provider<BackgroundSyncScheduler>((
  ref,
) {
  // Deliberately not disposed with the provider: a pending OS task must
  // survive app restarts. Cancellation is an explicit state change (logout
  // or sync off), never provider teardown.
  return createPlatformBackgroundSyncScheduler();
});

final backgroundSyncRegistrationProvider = Provider<BackgroundSyncRegistration>(
  (ref) => BackgroundSyncRegistration(ref.watch(backgroundSyncSchedulerProvider)),
);

/// Keeps the OS background task in step with the same gates the foreground
/// engine uses: a server URL, a logged-in account, and the sync flag.
///
/// Rebuilds on any of those changes. Login arms the task; logout (which
/// clears tokens and sets the flag false) cancels it. The registration
/// object collapses repeated rebuilds into one OS call.
final backgroundSyncRuntimeProvider = Provider<void>((ref) {
  final settingsAsync = ref.watch(syncSettingsProvider);
  final accountAsync = ref.watch(accountAuthProvider);
  final flagsAsync = ref.watch(featureFlagsProvider);
  final registration = ref.watch(backgroundSyncRegistrationProvider);

  // Cold start resolves these asynchronously. Acting on partial state would
  // cancel a task left by the previous session and immediately re-register
  // it on every launch; wait until all three answers are in.
  if (settingsAsync.isLoading ||
      accountAsync.isLoading ||
      flagsAsync.isLoading) {
    return;
  }

  final settings = settingsAsync.valueOrNull;
  final account = accountAsync.valueOrNull;
  final flags = flagsAsync.valueOrNull;

  final enabled =
      settings?.baseUrl != null &&
      account?.email != null &&
      (flags?.isEnabled(FeatureFlag.sync) ?? false);

  unawaited(
    registration.setEnabled(enabled).catchError((Object error) {
      debugPrint(
        'background sync: ${enabled ? 'enable' : 'cancel'} failed: $error',
      );
    }),
  );
});
