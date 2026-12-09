import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/ui/r9/pages/ai_proposal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';
import '../../support/r9_harness.dart';

/// §18.2: applying a proposal is one atomic write. A batch that names several
/// reminders either writes the parent and every reminder, or writes nothing at
/// all. Each reminder carries its own relative rule.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({AppDatabase db, ProviderContainer container, int calendarId})>
  setup() async {
    SharedPreferences.setMockInitialValues({});
    final db = createTestDatabase();
    addTearDown(db.close);
    final calendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Personal',
            color: const Value('#5F7183'),
            isDefault: const Value(true),
          ),
        );
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    return (db: db, container: container, calendarId: calendarId);
  }

  R9ProposalItem todo({
    required int calendarId,
    required DateTime due,
    String key = 'parent',
  }) => R9ProposalItem(
    kind: R9ProposalKind.todo,
    kindLabel: 'To-do',
    calendarId: calendarId,
    title: 'Submit the report',
    due: due,
    dueHasTime: true,
    attachKey: key,
    text: 'Create to-do',
  );

  R9ProposalItem reminder({
    required int calendarId,
    required int minutes,
    String? parentKey,
    int? todoId,
    DateTime? occurrenceDate,
    String text = 'Reminder',
  }) => R9ProposalItem(
    kind: R9ProposalKind.reminder,
    kindLabel: 'Reminder',
    calendarId: calendarId,
    parentKey: parentKey,
    todoId: todoId,
    occurrenceDate: occurrenceDate,
    remindMinutes: minutes,
    text: text,
  );

  test('parent and every reminder land in one batch', () async {
    final env = await setup();
    final db = env.db;
    final container = env.container;
    final calendarId = env.calendarId;
    final now = DateTime.now();
    final due = DateTime(now.year, now.month, now.day + 2, 15);
    final items = [
      todo(calendarId: calendarId, due: due),
      reminder(calendarId: calendarId, minutes: 1440, parentKey: 'parent'),
      reminder(calendarId: calendarId, minutes: 60, parentKey: 'parent'),
    ];

    final result = await container
        .read(r9ProposalApplierProvider)
        .apply('Submit the report, remind me 1 day and 1 hour before', items);

    expect(result.failed, 0);
    expect(result.failures, isEmpty);
    expect(result.applied, 3);
    expect(result.record.undoSnapshot, hasLength(3));
    expect(result.record.applied, isTrue);

    final todos = await db.select(db.todos).get();
    expect(todos, hasLength(1));
    final reminders = await db.select(db.reminders).get();
    expect(reminders, hasLength(2));
    expect(reminders.map((row) => row.triggerTime).toSet(), {
      due.subtract(const Duration(days: 1)),
      due.subtract(const Duration(hours: 1)),
    });
    // The rule travels as an offset from the parent's due, not as a bare time.
    expect(reminders.map((row) => row.offsetSeconds).toSet(), {86400, 3600});
    expect(container.read(r9AiProposalsProvider), hasLength(1));
  });

  test('one unusable lead rolls the whole batch back', () async {
    final env = await setup();
    final db = env.db;
    final container = env.container;
    final calendarId = env.calendarId;
    final due = DateTime.now().add(const Duration(minutes: 30));
    final items = [
      todo(calendarId: calendarId, due: due),
      // 1 hour before a due 30 minutes away is already in the past.
      reminder(calendarId: calendarId, minutes: 60, parentKey: 'parent'),
    ];

    final result = await container
        .read(r9ProposalApplierProvider)
        .apply('Submit the report, remind me 1 hour before', items);

    expect(result.applied, 0);
    expect(result.failed, 1);
    expect(result.failures, isNotEmpty);
    expect(result.record.applied, isFalse);
    expect(items.last.error, isNotNull);
    expect(items.first.status, R9ProposalStatus.pending);
    // Nothing landed — not even the valid parent.
    expect(await db.select(db.todos).get(), isEmpty);
    expect(await db.select(db.reminders).get(), isEmpty);
    expect(container.read(r9AiProposalsProvider), isEmpty);
  });

  test('an event carries its reminders the same way a to-do does', () async {
    final env = await setup();
    final db = env.db;
    final container = env.container;
    final calendarId = env.calendarId;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day + 2, 10);
    final items = [
      R9ProposalItem(
        kind: R9ProposalKind.event,
        kindLabel: 'Event',
        calendarId: calendarId,
        title: 'Team review',
        eventStart: start,
        eventEnd: start.add(const Duration(hours: 1)),
        attachKey: 'event',
        text: 'Create event',
      ),
      reminder(calendarId: calendarId, minutes: 1440, parentKey: 'event'),
      reminder(calendarId: calendarId, minutes: 30, parentKey: 'event'),
    ];

    final result = await container
        .read(r9ProposalApplierProvider)
        .apply('Team review, remind me 1 day and 30 minutes before', items);

    expect(result.applied, 3);
    expect(await db.select(db.events).get(), hasLength(1));
    final reminders = await db.select(db.reminders).get();
    expect(reminders, hasLength(2));
    expect(reminders.every((row) => row.parentType == 'event'), isTrue);
    expect(reminders.map((row) => row.triggerTime).toSet(), {
      start.subtract(const Duration(days: 1)),
      start.subtract(const Duration(minutes: 30)),
    });
  });

  test(
    'a recurring target must name an occurrence, and its rule keeps the lead',
    () async {
      final env = await setup();
      final db = env.db;
      final container = env.container;
      final calendarId = env.calendarId;
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day + 1, 15);
      final todoId = await seedRecurringTodo(
        db,
        summary: 'Daily report',
        start: start,
        calendarId: calendarId,
      );

      final missingOccurrence = [
        reminder(
          calendarId: calendarId,
          minutes: 60,
          todoId: todoId,
          text: 'Daily report',
        ),
      ];
      final rejected = await container
          .read(r9ProposalApplierProvider)
          .apply('Remind me 1 hour before Daily report', missingOccurrence);
      expect(rejected.applied, 0);
      expect(rejected.failed, 1);
      expect(await db.select(db.reminders).get(), isEmpty);

      final withOccurrence = [
        reminder(
          calendarId: calendarId,
          minutes: 60,
          todoId: todoId,
          occurrenceDate: DateTime(start.year, start.month, start.day),
          text: 'Daily report',
        ),
      ];
      final applied = await container
          .read(r9ProposalApplierProvider)
          .apply('Remind me 1 hour before Daily report', withOccurrence);
      expect(applied.applied, 1);
      final rows = await db.select(db.reminders).get();
      expect(rows, hasLength(1));
      // The occurrence's own moment is the reference, so the stored rule is the
      // lead itself and the planner can project it across the series.
      expect(rows.single.offsetSeconds, 3600);
      expect(rows.single.triggerTime, start.subtract(const Duration(hours: 1)));
    },
  );
}
