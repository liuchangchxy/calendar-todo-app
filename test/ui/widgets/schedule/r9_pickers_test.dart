import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/widgets/schedule/due_picker.dart';
import 'package:dayspark/ui/widgets/schedule/schedule_picker.dart';

Widget _host(void Function(DuePickerResult?)? onResult) {
  return MaterialApp(
    localizationsDelegates: const [
      ...AppLocalizations.localizationsDelegates,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              final result = await showDuePicker(
                context,
                initial: DateTime(2026, 10, 30, 18),
                initialHasTime: true,
                allowClear: true,
              );
              onResult?.call(result);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('due picker returns the tapped day and keeps the clock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    DuePickerResult? result;
    await tester.pumpWidget(_host((value) => result = value));
    await tester.tap(find.text('open'));
    await _settle(tester);

    expect(find.byKey(const ValueKey('r9-day-2026-10-31')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('r9-day-2026-10-31')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    expect(result, isNotNull);
    expect(result!.date, DateTime(2026, 10, 31, 18));
    expect(result!.hasTime, isTrue);
  });

  testWidgets('due picker can clear and reports the kind switch', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    DuePickerResult? result;
    await tester.pumpWidget(_host((value) => result = value));
    await tester.tap(find.text('open'));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('due-kind-date')));
    await tester.pump();
    await tester.tap(find.text('Apply'));
    await _settle(tester);
    expect(result!.date, DateTime(2026, 10, 30));
    expect(result!.hasTime, isFalse);

    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.tap(find.text('Clear deadline'));
    await _settle(tester);
    expect(result!.cleared, isTrue);
  });

  schedulePickerTests();
}

Widget _scheduleHost(
  AppDatabase db,
  void Function(ScheduleSelection?)? onResult,
) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp(
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                final result = await showSchedulePicker(
                  context,
                  initialStart: DateTime(2026, 10, 30, 23),
                  initialEnd: DateTime(2026, 10, 31),
                );
                onResult?.call(result);
              },
              child: const Text('open schedule'),
            ),
          ),
        ),
      ),
    ),
  );
}

void schedulePickerTests() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final calendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Personal',
            color: const Value('#2196F3'),
          ),
        );
    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Existing task',
          ),
        );
    await db
        .into(db.taskAllocations)
        .insert(
          TaskAllocationsCompanion.insert(
            todoId: Value(todoId),
            startAt: DateTime(2026, 10, 30, 10).toUtc(),
            endAt: DateTime(2026, 10, 30, 11).toUtc(),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('schedule picker shows the day and allows crossing midnight', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    ScheduleSelection? result;
    await tester.pumpWidget(_scheduleHost(db, (value) => result = value));
    await tester.tap(find.text('open schedule'));
    await _settle(tester);

    // §5.6: what else sits on that day is part of the answer.
    expect(find.text('10:00–11:00'), findsOneWidget);
    expect(find.text('Existing task'), findsOneWidget);

    // 23:00 + 4 h = 03:00 the next day, and the picker says so.
    await tester.tap(find.byKey(const ValueKey('schedule-length-240')));
    await tester.pump();
    expect(find.text('Next day'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    expect(result, isNotNull);
    expect(result!.start, DateTime(2026, 10, 30, 23));
    expect(result!.end, DateTime(2026, 10, 31, 3));
    expect(result!.crossesMidnight, isTrue);
  });

  testWidgets('schedule picker fits a phone sheet', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    ScheduleSelection? result;
    await tester.pumpWidget(_scheduleHost(db, (value) => result = value));
    await tester.tap(find.text('open schedule'));
    await _settle(tester);

    // The bottom sheet must not overflow at phone height; Apply is pinned and
    // the day context is still visible.
    expect(find.text('Apply'), findsOneWidget);
    expect(find.byKey(const ValueKey('r9-day-2026-10-30')), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await _settle(tester);
    expect(result, isNotNull);
  });
}
