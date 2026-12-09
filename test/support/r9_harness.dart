import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/r9/shell.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_database.dart';

/// Rebuilds the live shell with a new deep-link query so tests can exercise
/// consecutive links (the app itself uses one shell and `didUpdateWidget`).
Future<void> updateR9Query(
  WidgetTester tester,
  AppDatabase db,
  Map<String, String> initialQuery, {
  Locale locale = const Locale('zh'),
  Map<String, Object> preferences = const {},
  List<Override> overrides = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db), ...overrides],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: R9AppShell(initialQuery: initialQuery),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps the real R9 shell against an in-memory database.
///
/// The shell starts at Today with one default calendar, exactly like a fresh
/// install, so tests exercise the same provider graph as the app instead of a
/// hand-built widget tree. Pass [desktop] for the two-column 1440px layout.
Future<AppDatabase> pumpR9App(
  WidgetTester tester, {
  Locale locale = const Locale('zh'),
  bool desktop = false,
  Map<String, Object> preferences = const {},
  Map<String, String> initialQuery = const {},
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'app_locale': locale.languageCode,
    'theme_mode': 'light',
    'calendar_view_mode': 'week',
    ...preferences,
  });
  FlutterSecureStorage.setMockInitialValues({});

  if (desktop) {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  final db = createTestDatabase();
  addTearDown(db.close);
  await db
      .into(db.calendars)
      .insert(
        CalendarsCompanion.insert(
          name: 'Personal',
          color: const Value('#5F7183'),
          isDefault: const Value(true),
        ),
      );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db), ...overrides],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: R9AppShell(initialQuery: initialQuery),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

/// Runs a widget test against the R9 shell and unmounts it before flutter_test
/// checks for pending timers.
///
/// Drift schedules a zero-duration timer when a query stream is cancelled while
/// the ProviderScope is disposed. That cancellation happens during the test's
/// own frame, but `addTearDown` runs after `_verifyInvariants`, so the flush has
/// to live inside the test body.
void r9TestWidgets(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
    }
  });
}

/// Inserts one to-do through the real record writer and returns its id.
Future<int> seedTodo(
  AppDatabase db, {
  required String summary,
  int? calendarId,
  DateTime? dueDate,
  bool dueHasTime = false,
  int priority = 0,
  String status = 'NEEDS-ACTION',
}) async {
  final calendar = calendarId ?? (await db.select(db.calendars).get()).first.id;
  return db
      .into(db.todos)
      .insert(
        TodosCompanion.insert(
          calendarId: calendar,
          summary: summary,
          status: Value(status),
          priority: Value(priority),
          dueDate: Value(dueDate),
          dueHasTime: Value(dueHasTime),
        ),
      );
}

/// Inserts a real recurring series (complete RecurrenceSpec) and returns its
/// id. [start] is the series anchor; pass a DATE-only [dueHasTime] false to
/// exercise a pure-date series.
Future<int> seedRecurringTodo(
  AppDatabase db, {
  required String summary,
  required DateTime start,
  String rrule = 'FREQ=DAILY;COUNT=7',
  bool dueHasTime = true,
  int? calendarId,
  String timeZone = 'Asia/Shanghai',
}) async {
  final calendar = calendarId ?? (await db.select(db.calendars).get()).first.id;
  final local = start.toLocal();
  final anchorValue = dueHasTime
      ? LocalDateTime(
          local.year,
          local.month,
          local.day,
          local.hour,
          local.minute,
          0,
        )
      : LocalDate(local.year, local.month, local.day);
  return RecordScope.run(
    db,
    (tx) => TodoWriter.create(
      db,
      tx,
      TodosCompanion.insert(
        calendarId: calendar,
        summary: summary,
        dueDate: Value(start),
        dueHasTime: Value(dueHasTime),
        rrule: Value(rrule),
      ),
      recurrenceSpec: RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.due,
          value: anchorValue,
        ),
        timeZone: timeZone,
        rrule: rrule,
      ),
    ),
  );
}
