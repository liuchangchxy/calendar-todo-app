import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/todos_table.dart';
import '../tables/tags_table.dart';
import '../tables/calendars_table.dart';
import '../../../../domain/services/search_relevance.dart';
import '../tables/todo_tags_table.dart';
import '../tables/attachments_table.dart';
import '../tables/reminders_table.dart';

part 'todos_dao.g.dart';

@DriftAccessor(tables: [Todos, TodoTags, Attachments, Reminders, Tags, Calendars])
class TodosDao extends DatabaseAccessor<AppDatabase> with _$TodosDaoMixin {
  TodosDao(super.db);

  Stream<List<Todo>> watchPending() {
    return (select(todos)
          ..where(
            (t) =>
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.deletedAt.isNull() &
                t.parentId.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.priority),
            (t) => OrderingTerm.asc(t.dueDate),
          ]))
        .watch();
  }

  Future<void> markComplete(int id) {
    return (update(todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        status: const Value('COMPLETED'),
        completedAt: Value(DateTime.now()),
        percentComplete: const Value(100),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markIncomplete(int id) {
    return (update(todos)..where((t) => t.id.equals(id))).write(
      TodosCompanion(
        status: const Value('NEEDS-ACTION'),
        completedAt: const Value(null),
        percentComplete: const Value(0),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<List<Todo>> watchCompleted() {
    return (select(todos)
          ..where(
            (t) =>
                t.status.equals('COMPLETED') &
                t.deletedAt.isNull() &
                t.parentId.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
        .watch();
  }

  Stream<List<Todo>> watchByDueDate(DateTime date) {
    final startOfDay = date.isUtc
        ? DateTime.utc(date.year, date.month, date.day)
        : DateTime(date.year, date.month, date.day);
    final endOfDay = date.isUtc
        ? DateTime.utc(date.year, date.month, date.day + 1)
        : DateTime(date.year, date.month, date.day + 1);
    return (select(todos)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.dueDate.isBiggerOrEqualValue(startOfDay) &
              t.dueDate.isSmallerThanValue(endOfDay),
        ))
        .watch();
  }

  Stream<List<Todo>> watchOverdue() {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return (select(todos)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
              t.dueDate.isNotNull() &
              t.dueDate.isSmallerThanValue(today),
        ))
        .watch();
  }

  Future<List<Todo>> getOverduePending() {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    return (select(todos)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
              t.dueDate.isNotNull() &
              t.dueDate.isSmallerThanValue(today),
        ))
        .get();
  }

  Future<List<Todo>> getSchedulableTodos() {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Stream<List<Todo>> watchActiveRecurring() {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                (t.rrule.isNotNull() | t.recurrenceRule.isNotNull()),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Future<List<Todo>> getSchedulableOrdinaryTodos() {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.rrule.isNull() &
                t.recurrenceRule.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
  }

  Stream<List<Todo>> watchOrdinaryDueBetween(DateTime start, DateTime end) {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.rrule.isNull() &
                t.recurrenceRule.isNull() &
                t.dueDate.isBiggerOrEqualValue(start) &
                t.dueDate.isSmallerThanValue(end),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.priority),
          ]))
        .watch();
  }

  Stream<List<Todo>> watchOrdinaryOverdue(DateTime startOfDay) {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.rrule.isNull() &
                t.recurrenceRule.isNull() &
                t.dueDate.isNotNull() &
                t.dueDate.isSmallerThanValue(startOfDay),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.dueDate),
            (t) => OrderingTerm.asc(t.priority),
          ]))
        .watch();
  }

  Stream<List<Todo>> watchOrdinaryUnplanned() {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.rrule.isNull() &
                t.recurrenceRule.isNull() &
                t.dueDate.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Stream<List<Todo>> watchOrdinaryCompletedOn(DateTime start, DateTime end) {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.equals('COMPLETED') &
                t.rrule.isNull() &
                t.recurrenceRule.isNull() &
                t.completedAt.isBiggerOrEqualValue(start) &
                t.completedAt.isSmallerThanValue(end),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
        .watch();
  }

  Future<void> upsert(Todo entry) {
    return into(todos).insertOnConflictUpdate(entry);
  }

  /// §14.2/§14.3: title, notes, tag name and calendar name all match, and
  /// the order is relevance first — exact title, title prefix, title
  /// contains, tag/calendar, then notes. Within a tier unfinished work comes
  /// first, then the nearest deadline; finished rows sink to the bottom.
  Future<List<Todo>> searchTodos(
    String query, {
    int limit = 100,
    int offset = 0,
  }) {
    final pattern = SearchPattern(query);
    if (pattern.needle.isEmpty) return Future.value(const <Todo>[]);
    final summary = todos.summary.lower();
    final notes = todos.description.lower();
    final tagHit = existsQuery(
      select(todoTags).join([
        innerJoin(tags, tags.id.equalsExp(todoTags.tagId)),
      ])..where(
        todoTags.todoId.equalsExp(todos.id) &
            tags.name.lower().like(pattern.contains, escapeChar: kSearchLikeEscape),
      ),
    );
    final calendarHit = existsQuery(
      select(calendars)..where(
        (c) =>
            todos.calendarId.equalsExp(c.id) &
            c.name.lower().like(
              pattern.contains,
              escapeChar: kSearchLikeEscape,
            ),
      ),
    );
    // Strongest match wins, so the strongest test is applied last: each
    // statement overwrites the rank set by the weaker ones below it.
    var rank = const Variable(SearchTier.notes).iif(
      notes.like(pattern.contains, escapeChar: kSearchLikeEscape),
      const Variable(SearchTier.none),
    );
    rank = const Variable(SearchTier.tagOrCalendar).iif(
      tagHit | calendarHit,
      rank,
    );
    rank = const Variable(SearchTier.titleContains).iif(
      summary.like(pattern.contains, escapeChar: kSearchLikeEscape),
      rank,
    );
    rank = const Variable(SearchTier.titlePrefix).iif(
      summary.like(pattern.prefix, escapeChar: kSearchLikeEscape),
      rank,
    );
    rank = const Variable(SearchTier.exactTitle).iif(
      summary.equals(pattern.needle),
      rank,
    );
    final unfinished = todos.status.isNotIn(const ['COMPLETED', 'CANCELLED']);
    final hasDue = todos.dueDate.isNotNull();
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                (summary.like(pattern.contains, escapeChar: kSearchLikeEscape) |
                    notes.like(pattern.contains, escapeChar: kSearchLikeEscape) |
                    tagHit |
                    calendarHit),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(rank),
            (t) => OrderingTerm.desc(unfinished),
            (t) => OrderingTerm.desc(hasDue),
            (t) => OrderingTerm.asc(t.dueDate),
            (t) => OrderingTerm.desc(t.updatedAt),
          ])
          ..limit(limit, offset: offset))
        .get();
  }

  Stream<List<Todo>> watchPendingByTags(List<int> tagIds) {
    final query =
        select(
            todos,
          ).join([innerJoin(todoTags, todoTags.todoId.equalsExp(todos.id))])
          ..where(
            todos.deletedAt.isNull() &
                todos.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                todos.parentId.isNull(),
          )
          ..where(todoTags.tagId.isIn(tagIds))
          ..groupBy([todos.id])
          ..orderBy([
            OrderingTerm.asc(todos.priority),
            OrderingTerm.asc(todos.dueDate),
          ]);
    return query.map((row) => row.readTable(todos)).watch();
  }

  Stream<List<Todo>> watchInbox() {
    return (select(todos)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.status.isNotIn(const ['COMPLETED', 'CANCELLED']) &
                t.dueDate.isNull() &
                t.parentId.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.priority),
          ]))
        .watch();
  }

  Stream<List<Todo>> watchDeleted() {
    return (select(todos)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .watch();
  }

  Stream<List<Todo>> watchAllNotDeleted() {
    return (select(todos)
          ..where(
            (t) => t.deletedAt.isNull() & t.parentId.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.status),
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.dueDate),
          ]))
        .watch();
  }

  Future<void> emptyTrash() async {
    final deleted = await (select(todos)..where((t) => t.deletedAt.isNotNull())).get();
    final ids = deleted.map((t) => t.id).toList();
    if (ids.isEmpty) return;
    await transaction(() async {
      for (final id in ids) {
        await (delete(todoTags)..where((t) => t.todoId.equals(id))).go();
      }
      await (delete(attachments)..where((t) => t.parentType.equals('todo') & t.parentId.isIn(ids))).go();
      await (delete(reminders)..where((t) => t.parentType.equals('todo') & t.parentId.isIn(ids))).go();
      await (delete(todos)..where((t) => t.id.isIn(ids))).go();
    });
  }

  /// Watch subtasks (non-deleted) for a given parent todo.
  Stream<List<Todo>> watchSubtasks(int parentId) {
    return (select(todos)
          ..where(
            (t) =>
                t.parentId.equals(parentId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.sortOrder),
            (t) => OrderingTerm.asc(t.priority),
          ]))
        .watch();
  }

  /// Set parent for a todo (null to remove parent).
  Future<void> setParent(int todoId, int? parentId) {
    return (update(todos)..where((t) => t.id.equals(todoId))).write(
      TodosCompanion(
        parentId: Value(parentId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Update the sort order for a list of todo IDs in batch.
  /// Preserves the sortOrder range of the involved items to prevent polluting
  /// global sortOrder when reordering a filtered/subset list.
  Future<void> updateSortOrders(List<int> ids) async {
    if (ids.isEmpty) return;
    await transaction(() async {
      final rows = await (select(todos)..where((t) => t.id.isIn(ids))).get();
      final existingOrders = rows.map((r) => r.sortOrder).toList()..sort();
      for (var i = 0; i < ids.length; i++) {
        final newOrder = i < existingOrders.length ? existingOrders[i] : i;
        await (update(todos)..where((t) => t.id.equals(ids[i]))).write(
          TodosCompanion(sortOrder: Value(newOrder), updatedAt: Value(DateTime.now())),
        );
      }
    });
  }
}
