import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late int calendarId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    calendarId = (await db.select(db.calendars).get()).single.id;
  });

  tearDown(() async {
    await db.close();
  });

  Future<Todo> row(int id) =>
      (db.select(db.todos)..where((t) => t.id.equals(id))).getSingle();

  Future<int> createTodo(DateTime due) async {
    return RecordScope.run(
      db,
      (tx) => TodoWriter.create(
        db,
        tx,
        TodosCompanion.insert(
          calendarId: calendarId,
          summary: 'Report',
          dueDate: Value(due),
        ),
      ),
    );
  }

  Future<int> addAllocation(
    int todoId, {
    required DateTime start,
    required Duration length,
  }) {
    return RecordScope.run(db, (tx) async {
      final id = await db
          .into(db.taskAllocations)
          .insert(
            TaskAllocationsCompanion.insert(
              todoId: Value(todoId),
              startAt: start,
              endAt: start.add(length),
            ),
          );
      tx.taskAllocationChanged(id);
      return id;
    });
  }

  test('completion releases future allocations and marks the window', () async {
    final todoId = await createTodo(
      DateTime.now().add(const Duration(days: 3)),
    );
    final future = await addAllocation(
      todoId,
      start: DateTime.now().add(const Duration(hours: 2)),
      length: const Duration(hours: 1),
    );
    final past = await addAllocation(
      todoId,
      start: DateTime.now().subtract(const Duration(hours: 3)),
      length: const Duration(hours: 1),
    );

    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
    );

    final allocations = await db.select(db.taskAllocations).get();
    final released = allocations.firstWhere((a) => a.id == future);
    final untouched = allocations.firstWhere((a) => a.id == past);
    expect(released.state, 'invalidatedByCompletion');
    expect(untouched.state, 'active', reason: 'plan already consumed');
    expect((await row(todoId)).completionReversibleUntil, isNotNull);
  });

  test('explicit Undo restores exactly what the completion released', () async {
    final todoId = await createTodo(
      DateTime.now().add(const Duration(days: 3)),
    );
    final future = await addAllocation(
      todoId,
      start: DateTime.now().add(const Duration(hours: 2)),
      length: const Duration(hours: 1),
    );

    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
    );
    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(
        db,
        tx,
        todoId,
        isCompleted: false,
        restoreReleasedAllocations: true,
      ),
    );

    final allocation = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(future))).getSingle();
    expect(allocation.state, 'active');
    expect((await row(todoId)).completionReversibleUntil, isNull);
  });

  test('an ordinary cancel-completion never resurrects the plan', () async {
    final todoId = await createTodo(
      DateTime.now().add(const Duration(days: 3)),
    );
    final future = await addAllocation(
      todoId,
      start: DateTime.now().add(const Duration(hours: 2)),
      length: const Duration(hours: 1),
    );

    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
    );
    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: false),
    );

    final allocation = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(future))).getSingle();
    expect(
      allocation.state,
      'invalidatedByCompletion',
      reason: 'cancelling completion is not an undo of the released schedule',
    );
    expect((await row(todoId)).completionReversibleUntil, isNull);
  });

  test('a cancelled allocation stays cancelled through the undo', () async {
    final todoId = await createTodo(
      DateTime.now().add(const Duration(days: 3)),
    );
    final future = await addAllocation(
      todoId,
      start: DateTime.now().add(const Duration(hours: 2)),
      length: const Duration(hours: 1),
    );

    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
    );
    // The user explicitly cancelled one of the released blocks.
    await (db.update(db.taskAllocations)..where((a) => a.id.equals(future)))
        .write(const TaskAllocationsCompanion(state: Value('cancelledByUser')));
    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(
        db,
        tx,
        todoId,
        isCompleted: false,
        restoreReleasedAllocations: true,
      ),
    );

    final allocation = await (db.select(
      db.taskAllocations,
    )..where((a) => a.id.equals(future))).getSingle();
    expect(
      allocation.state,
      'cancelledByUser',
      reason: 'the newer explicit decision wins over the undo',
    );
  });

  test('editing the todo closes the undo window', () async {
    final todoId = await createTodo(
      DateTime.now().add(const Duration(days: 3)),
    );
    await addAllocation(
      todoId,
      start: DateTime.now().add(const Duration(hours: 2)),
      length: const Duration(hours: 1),
    );
    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(db, tx, todoId, isCompleted: true),
    );
    await RecordScope.run(
      db,
      (tx) => TodoWriter.updateTodo(
        db,
        tx,
        todoId,
        const TodosCompanion(summary: Value('Report (revised)')),
      ),
    );
    expect((await row(todoId)).completionReversibleUntil, isNull);

    // Even an explicit Undo cannot bring the plan back after a newer edit:
    // the marker is what makes the undo still refer to the last action.
    await RecordScope.run(
      db,
      (tx) => TodoWriter.setCompletion(
        db,
        tx,
        todoId,
        isCompleted: false,
        restoreReleasedAllocations: true,
      ),
    );
    final allocation = (await db.select(db.taskAllocations).get()).single;
    expect(allocation.state, 'invalidatedByCompletion');
  });
}
