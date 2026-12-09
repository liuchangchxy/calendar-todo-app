import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/utils/default_calendar.dart';
import 'package:dayspark/domain/utils/due_semantics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('due semantics', () {
    test('a date-only deadline never reports a clock, even at midnight', () {
      expect(dueHasClock(DateTime(2026, 10, 5)), isFalse);
      expect(
        dueHasClock(DateTime(2026, 10, 5), explicit: false),
        isFalse,
        reason: 'explicit date-only survives a midnight value',
      );
      expect(
        dueHasClock(DateTime(2026, 10, 5, 9, 30), explicit: true),
        isTrue,
        reason: 'an explicit clock is not overridden by the hour test',
      );
    });

    test('legacy rows fall back to the old midnight rule', () {
      expect(dueHasClock(DateTime(2026, 10, 5, 9)), isTrue);
      expect(dueHasClock(DateTime(2026, 10, 5, 0, 0)), isFalse);
    });

    test('a cleared deadline has no kind at all', () {
      expect(dueKindFor(null, withTime: true), isNull);
      expect(dueValueFor(DateTime(2026, 10, 5, 9), withTime: false),
          DateTime(2026, 10, 5));
    });
  });

  group('default calendar', () {
    test('the flagged calendar wins over the first row', () async {
      final first = await db
          .into(db.calendars)
          .insert(CalendarsCompanion.insert(name: 'Work'));
      final id = await db
          .into(db.calendars)
          .insert(CalendarsCompanion.insert(name: 'Personal'));
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      await container.read(setDefaultCalendarProvider)(id);

      final calendars = await (db.select(
        db.calendars,
      )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
      expect(defaultCalendarIdOf(calendars), id);
      expect(first, isNot(id));
      expect(calendars.where((row) => row.isDefault), hasLength(1));
    });

    test('deleting the default moves the flag to a survivor', () async {
      final keep = (await db.select(db.calendars).get()).single;
      final extra = await db
          .into(db.calendars)
          .insert(CalendarsCompanion.insert(name: 'Work'));
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      await container.read(setDefaultCalendarProvider)(extra);
      await container.read(deleteCalendarProvider)(extra);

      final calendars = await (db.select(db.calendars)).get();
      expect(calendars.single.id, keep.id);
      expect(calendars.single.isDefault, isTrue);
    });

    test('a new object lands in the default calendar, not row one', () async {
      final seeded = (await db.select(db.calendars).get()).single;
      final work = await db
          .into(db.calendars)
          .insert(CalendarsCompanion.insert(name: 'Work', sortOrder: const Value(0)));
      // Lower sort order, but not the default: sort order must not decide.
      await (db.update(db.calendars)..where((row) => row.id.equals(seeded.id)))
          .write(const CalendarsCompanion(sortOrder: Value(5)));

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      await container.read(setDefaultCalendarProvider)(work);

      final calendars = await (db.select(
        db.calendars,
      )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
      expect(calendars.first.id, work, reason: 'row one is Work');
      expect(
        defaultCalendarIdOf(calendars),
        work,
        reason: 'the answering calendar is the flagged one',
      );

      await container.read(createTodoProvider)(
        calendarId: defaultCalendarIdOf(calendars)!,
        summary: 'Filed correctly',
        priority: 0,
        status: 'NEEDS-ACTION',
      );
      final todo = (await db.select(db.todos).get()).single;
      expect(todo.calendarId, work);
    });
  });

  test('a due kind round-trips through a todo write', () async {
    final calendarId = (await db.select(db.calendars).get()).single.id;
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final dateOnlyId = await container.read(createTodoProvider)(
      calendarId: calendarId,
      summary: 'Date only',
      priority: 0,
      status: 'NEEDS-ACTION',
      dueDate: DateTime(2026, 10, 5, 9),
      dueHasTime: dueKindFor(DateTime(2026, 10, 5, 9), withTime: false),
    );
    final timedId = await container.read(createTodoProvider)(
      calendarId: calendarId,
      summary: 'Has a clock',
      priority: 0,
      status: 'NEEDS-ACTION',
      dueDate: DateTime(2026, 10, 5, 9),
      dueHasTime: dueKindFor(DateTime(2026, 10, 5, 9), withTime: true),
    );

    final rows = await (db.select(db.todos)).get();
    final dateOnly = rows.firstWhere((row) => row.id == dateOnlyId);
    final timed = rows.firstWhere((row) => row.id == timedId);
    expect(dateOnly.dueHasTime, isFalse);
    expect(timed.dueHasTime, isTrue);
    // The stored instants disagree on purpose: the date-only one is at
    // midnight so no surface can read a clock into it.
    expect(dateOnly.dueDate, DateTime(2026, 10, 5));
    expect(timed.dueDate, DateTime(2026, 10, 5, 9));
  });
}
