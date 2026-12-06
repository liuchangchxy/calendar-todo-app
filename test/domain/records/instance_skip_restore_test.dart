import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/task_allocations_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/todo_occurrence.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late ProviderContainer container;
  late int calendarId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Personal',
            color: const Value('#5F7183'),
          ),
        );
    container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<int> createSeries() => RecordScope.run(
    db,
    (tx) => TodoWriter.create(
      db,
      tx,
      TodosCompanion.insert(
        calendarId: calendarId,
        summary: 'Daily review',
        rrule: const Value('FREQ=DAILY;COUNT=5'),
      ),
      recurrenceSpec: RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: RecurrenceAnchorSource.due,
          value: LocalDateTime(2026, 12, 7, 9, 0, 0),
        ),
        timeZone: 'Asia/Shanghai',
        rrule: 'FREQ=DAILY;COUNT=5',
      ),
    ),
  );

  Future<Todo> readTodo(int id) =>
      (db.select(db.todos)..where((row) => row.id.equals(id))).getSingle();

  test(
    'skipping one occurrence leaves the series and its rule intact',
    () async {
      final todoId = await createSeries();
      final todo = await readTodo(todoId);
      final occurrence = expandTodoOccurrences(
        todo,
        startInclusive: DateTime(2026, 12, 7),
        endExclusive: DateTime(2026, 12, 8),
      ).occurrences.single;

      await container.read(skipTodoInstanceProvider)(
        todoId: todoId,
        occurrenceId: occurrence.occurrenceId,
        skipped: true,
      );

      final after = await readTodo(todoId);
      expect(after.deletedAt, isNull);
      expect(after.rrule, 'FREQ=DAILY;COUNT=5');
      final state =
          await (db.select(db.taskInstanceStates)..where(
                (row) => row.occurrenceId.equals(occurrence.occurrenceId),
              ))
              .getSingle();
      expect(state.status, 'skipped');

      // Undo brings the instance back without minting a new series.
      await container.read(skipTodoInstanceProvider)(
        todoId: todoId,
        occurrenceId: occurrence.occurrenceId,
        skipped: false,
      );
      final restored = await (db.select(
        db.taskInstanceStates,
      )..where((row) => row.id.equals(state.id))).getSingle();
      expect(restored.status, 'pending');
      expect((await readTodo(todoId)).id, todoId);
    },
  );

  test(
    'undoing a completion restores only the plan that completion released',
    () async {
      final todoId = await createSeries();
      final todo = await readTodo(todoId);
      final occurrence = expandTodoOccurrences(
        todo,
        startInclusive: DateTime(2026, 12, 7),
        endExclusive: DateTime(2026, 12, 8),
      ).occurrences.single;
      final start = occurrence.resolvedStartInstant!.toLocal();

      final freshId = await container.read(createTaskAllocationProvider)(
        todoId: todoId,
        startAt: start,
        endAt: start.add(const Duration(hours: 1)),
        occurrenceId: occurrence.occurrenceId,
      );

      await container.read(toggleTodoProvider)(
        id: todoId,
        isCompleted: true,
        occurrenceId: occurrence.occurrenceId,
      );
      final state =
          await (db.select(db.taskInstanceStates)..where(
                (row) => row.occurrenceId.equals(occurrence.occurrenceId),
              ))
              .getSingle();
      final completedAt = state.completedAt!;

      // A block released by an earlier completion: same occurrence, same shape,
      // but an older invalidation instant. It must not come back with this undo.
      final staleId = await db
          .into(db.taskAllocations)
          .insert(
            TaskAllocationsCompanion.insert(
              todoId: Value(todoId),
              startAt: start.add(const Duration(days: 1)),
              endAt: start.add(const Duration(days: 1, hours: 1)),
              occurrenceId: Value(occurrence.occurrenceId),
              state: const Value('invalidatedByCompletion'),
              updatedAt: Value(
                completedAt.subtract(const Duration(minutes: 5)),
              ),
            ),
          );

      await container.read(toggleTodoProvider)(
        id: todoId,
        isCompleted: false,
        occurrenceId: occurrence.occurrenceId,
      );

      final fresh = await (db.select(
        db.taskAllocations,
      )..where((row) => row.id.equals(freshId))).getSingle();
      final stale = await (db.select(
        db.taskAllocations,
      )..where((row) => row.id.equals(staleId))).getSingle();
      expect(fresh.state, 'active');
      expect(stale.state, 'invalidatedByCompletion');
    },
  );

  test('cancelled plan undo restores the same allocation row', () async {
    final todoId = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: calendarId,
            summary: 'Write the report',
          ),
        );
    final allocationId = await container.read(createTaskAllocationProvider)(
      todoId: todoId,
      startAt: DateTime(2026, 12, 7, 10),
      endAt: DateTime(2026, 12, 7, 11),
    );

    await container.read(cancelTaskAllocationProvider)(allocationId);
    var row = await (db.select(
      db.taskAllocations,
    )..where((r) => r.id.equals(allocationId))).getSingle();
    expect(row.state, 'cancelledByUser');

    await container.read(restoreTaskAllocationProvider)(allocationId);
    row = await (db.select(
      db.taskAllocations,
    )..where((r) => r.id.equals(allocationId))).getSingle();
    expect(row.state, 'active');
    expect(row.id, allocationId);

    final all = await (db.select(db.taskAllocations)).get();
    expect(all, hasLength(1));
  });
}
