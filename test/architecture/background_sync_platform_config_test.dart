import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/domain/providers/feature_flags_provider.dart';
import 'package:dayspark/domain/sync/background_sync.dart';

/// Platform wiring is not exercised by Dart tests, so these guards pin the
/// declarations the OS actually reads: the WorkManager dependency, the
/// BGTaskScheduler identifier (Dart ↔ Info.plist ↔ AppDelegate), the
/// background modes, and the permissions Android needs to wake and run.
void main() {
  final root = Directory.current;

  String read(String relative) =>
      File('${root.path}/$relative').readAsStringSync();

  test('workmanager is a dependency and the web build never imports it', () {
    expect(
      read('pubspec.yaml'),
      contains(RegExp(r'^\s+workmanager:\s*\^0\.9\.', multiLine: true)),
    );

    final platform = read('lib/domain/sync/background_sync_platform.dart');
    expect(
      platform,
      contains("if (dart.library.io) 'background_sync_io.dart'"),
      reason: 'dart:io + workmanager must stay behind a conditional import',
    );

    final stub = read('lib/domain/sync/background_sync_stub.dart');
    expect(stub, isNot(contains('package:workmanager')));
    expect(stub, contains('NoopBackgroundSyncScheduler'));
  });

  test('the background isolate entry point stays tree-shaker reachable', () {
    final io = read('lib/domain/sync/background_sync_io.dart');
    expect(io, contains("@pragma('vm:entry-point')"));
    expect(io, contains('void backgroundSyncCallbackDispatcher()'));
    expect(io, contains('executeTask'));
    expect(io, contains('kBackgroundSyncUniqueName'));
  });

  test('registration is a network-constrained, keep-if-present periodic task', () {
    final io = read('lib/domain/sync/background_sync_io.dart');
    expect(io, contains('registerPeriodicTask'));
    expect(io, contains('NetworkType.connected'));
    expect(
      io,
      contains('ExistingPeriodicWorkPolicy.keep'),
      reason: 'a rebuild must not stack a second pending task',
    );
    expect(
      io,
      contains('initialDelay: kBackgroundSyncFrequency'),
      reason: 'iOS reads this as the BGAppRefresh earliest-begin date',
    );
    expect(io, contains('cancelByUniqueName'));
  });

  test('Android manifest grants the permissions a background round needs', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    for (final permission in const [
      'android.permission.INTERNET',
      'android.permission.WAKE_LOCK',
      'android.permission.RECEIVE_BOOT_COMPLETED',
    ]) {
      expect(manifest, contains(permission), reason: permission);
    }
    // WorkManager's own AAR contributes the JobService/Worker declarations;
    // the app does not declare a second scheduler.
    expect(manifest, contains('<application'));
  });

  test('iOS permits and registers the exact same BGAppRefresh identifier', () {
    final plist = read('ios/Runner/Info.plist');
    final appDelegate = read('ios/Runner/AppDelegate.swift');

    expect(
      plist,
      contains('<string>fetch</string>'),
      reason: 'UIBackgroundModes must include fetch',
    );
    expect(
      plist,
      contains('<string>$kBackgroundSyncUniqueName</string>'),
      reason: 'BGTaskSchedulerPermittedIdentifiers must list the Dart constant',
    );

    expect(appDelegate, contains('WorkmanagerPlugin.registerPeriodicTask'));
    expect(
      appDelegate,
      contains('withIdentifier: "$kBackgroundSyncUniqueName"'),
      reason: 'AppDelegate and Dart must agree on the identifier',
    );
    expect(appDelegate, contains('earliestBeginInSeconds'));
    expect(
      appDelegate,
      contains('WorkmanagerPlugin.setPluginRegistrantCallback'),
      reason: 'the headless engine needs the generated plugin registrant',
    );
    expect(appDelegate, contains('GeneratedPluginRegistrant.register'));
  });

  test('the runner reads the same persisted sync flag the app writes', () {
    expect(kBackgroundSyncFeatureFlagKey, 'feature_${FeatureFlag.sync.name}');
    expect(kBackgroundSyncTaskName, 'daysparkBackgroundSync');
    expect(kBackgroundSyncUniqueName, contains('.'));
  });
}
