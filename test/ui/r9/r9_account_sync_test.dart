import 'package:dayspark/domain/providers/cloud_sync_provider.dart';
import 'package:dayspark/domain/sync/cloud/cloud_sync_settings.dart';
import 'package:dayspark/domain/sync/cloud/cloud_webdav_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/sync/cloud/cloud_test_support.dart';
import '../../support/r9_harness.dart';

/// Account & sync is the only place a sync source is chosen (SPEC §17 keeps
/// it out of Settings' nine sections). These tests drive the real R9 shell
/// against an in-memory drive, so the form, persistence and source switch are
/// exercised the way the app builds them.
void main() {
  late MemoryCloudBackend backend;

  setUp(() {
    backend = MemoryCloudBackend();
  });

  List<Override> overrides() => [
    cloudSyncBackendFactoryProvider.overrideWithValue((config) => backend),
  ];

  Future<void> openAccount(WidgetTester tester) async {
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account & sync').first);
    await tester.pumpAndSettle();
  }

  Future<void> chooseWebDav(WidgetTester tester) async {
    await tester.tap(find.text('WebDAV'));
    await tester.pumpAndSettle();
  }

  r9TestWidgets('the source picker offers the server and WebDAV', (
    tester,
  ) async {
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      overrides: overrides(),
    );
    await openAccount(tester);

    expect(find.text('Sync source'), findsOneWidget);
    expect(find.text('Self-hosted Server'), findsOneWidget);
    expect(find.text('WebDAV'), findsOneWidget);

    // Null means "never chosen", which still reads as the server sign-in
    // form it was before the picker existed.
    expect(find.text('Server'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });

  r9TestWidgets('WebDAV settings persist; the password stays in secure storage', (
    tester,
  ) async {
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      overrides: overrides(),
    );
    await openAccount(tester);
    await chooseWebDav(tester);

    expect(find.text('WebDAV address'), findsOneWidget);
    expect(find.text('Document path'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'https://dav.example.com');
    await tester.enterText(fields.at(1), '/dayspark/sync.json');
    await tester.enterText(fields.at(2), 'alice');
    await tester.enterText(fields.at(3), 's3cret');
    await tester.pump();
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(PrefsCloudSyncSourceStore(prefs).read(), CloudSyncSource.webdav);
    final config = await PrefsCloudWebDavConfigStore(prefs).load();
    expect(config, isNotNull);
    expect(config!.baseUrl, 'https://dav.example.com');
    expect(config.documentPath, '/dayspark/sync.json');
    expect(config.username, 'alice');

    // The secret never lands in shared preferences (business-data-adjacent
    // storage); it is only in the platform secure store.
    expect(prefs.getString('cloud_webdav_password'), isNull);
    expect(
      prefs.getKeys().where((key) => prefs.get(key) == 's3cret'),
      isEmpty,
    );
    expect(
      await const FlutterSecureStorage().read(key: 'cloud_webdav_password'),
      's3cret',
    );
  });

  r9TestWidgets('an invalid address is refused before anything is saved', (
    tester,
  ) async {
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      overrides: overrides(),
    );
    await openAccount(tester);
    await chooseWebDav(tester);

    await tester.enterText(find.byType(TextField).at(0), 'not a url');
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('The address must be a complete http(s) URL.'),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(await PrefsCloudWebDavConfigStore(prefs).load(), isNull);
    expect(PrefsCloudSyncSourceStore(prefs).read(), CloudSyncSource.webdav);
  });

  r9TestWidgets('switching back to the server restores its sign-in form', (
    tester,
  ) async {
    await pumpR9App(
      tester,
      locale: const Locale('en'),
      overrides: overrides(),
    );
    await openAccount(tester);
    await chooseWebDav(tester);
    await tester.tap(find.text('Self-hosted Server'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(
      PrefsCloudSyncSourceStore(prefs).read(),
      CloudSyncSource.daysparkServer,
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('WebDAV address'), findsNothing);
  });
}
