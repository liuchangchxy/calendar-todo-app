import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/records/record_scope.dart';
import 'package:dayspark/domain/records/writers/event_writer.dart';
import 'package:dayspark/domain/records/writers/todo_writer.dart';
import 'package:dayspark/domain/sync/sync_outbox.dart';
import 'package:dayspark_contracts/dayspark_contracts.dart';

// Static range key ("startMs-endMs") is part of the provider contract
// (docs/CONSTRAINTS.md); autoDispose only releases unused instances.
final eventsInDateRangeProvider = StreamProvider.autoDispose
    .family<List<Event>, String>((ref, rangeKey) {
      final db = ref.watch(databaseProvider);
      // Parse range key: "startMs-endMs"
      final parts = rangeKey.split('-');
      final startMs = int.tryParse(parts[0]);
      final endMs = int.tryParse(parts.length > 1 ? parts[1] : '');
      if (startMs == null || endMs == null) {
        return Stream.value([]);
      }
      final start = DateTime.fromMillisecondsSinceEpoch(startMs);
      final end = DateTime.fromMillisecondsSinceEpoch(endMs);
      final stream = db.eventsDao.watchByDateRange(start, end);
      return stream;
    });

final eventCandidatesInDateRangeProvider = StreamProvider.autoDispose
    .family<List<Event>, String>((ref, rangeKey) {
      final db = ref.watch(databaseProvider);
      final parts = rangeKey.split('-');
      final startMs = int.tryParse(parts[0]);
      final endMs = int.tryParse(parts.length > 1 ? parts[1] : '');
      if (startMs == null || endMs == null) {
        return Stream.value([]);
      }
      final start = DateTime.fromMillisecondsSinceEpoch(startMs);
      final end = DateTime.fromMillisecondsSinceEpoch(endMs);
      return db.eventsDao.watchEventCandidates(start, end);
    });

final calendarsProvider = StreamProvider<List<Calendar>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.calendarsDao.watchAll();
});

/// One event row, kept live for the detail page so it never renders a stale
/// snapshot after an edit or a delete from another surface.
final liveEventProvider = StreamProvider.autoDispose
    .family<CalendaEventAdapter?, int>((ref, id) {
      final db = ref.watch(databaseProvider);
      return (db.select(
        db.events,
      )..where((row) => row.id.equals(id))).watchSingleOrNull().map((row) {
        if (row == null) return null;
        return CalendaEventAdapter.fromDrift(row);
      });
    });

final createEventProvider =
    Provider<
      Future<int> Function({
        required int calendarId,
        required String summary,
        required DateTime startDt,
        required DateTime endDt,
        required bool isAllDay,
        String? description,
        String? location,
        String? rrule,
      })
    >((ref) {
      final db = ref.read(databaseProvider);
      return ({
        required calendarId,
        required summary,
        required startDt,
        required endDt,
        required isAllDay,
        description,
        location,
        rrule,
      }) {
        // Row insert and outbox op share one transaction: either both
        // commit or neither does (SyncOutbox.enqueue seam).
        return RecordScope.run(
          db,
          (tx) => EventWriter.create(
            db,
            tx,
            EventsCompanion.insert(
              calendarId: calendarId,
              summary: summary,
              startDt: startDt,
              endDt: endDt,
              isAllDay: Value(isAllDay),
              description: Value(description),
              location: Value(location),
              rrule: Value(rrule),
            ),
          ),
        );
      };
    });

final updateEventProvider =
    Provider<Future<void> Function(int id, EventsCompanion data)>((ref) {
      final db = ref.read(databaseProvider);
      return (int id, EventsCompanion data) =>
          RecordScope.run(db, (tx) => EventWriter.update(db, tx, id, data));
    });

final deleteEventProvider = Provider<Future<void> Function(int)>((ref) {
  final db = ref.read(databaseProvider);
  return (int id) =>
      RecordScope.run(db, (tx) => EventWriter.softDelete(db, tx, id));
});

/// Excludes a single occurrence from a recurring series (RFC 5545 EXDATE).
final excludeEventOccurrenceProvider =
    Provider<
      Future<void> Function({
        required int id,
        required DateTime occurrenceStart,
      })
    >((ref) {
      final db = ref.read(databaseProvider);
      return ({required int id, required DateTime occurrenceStart}) =>
          RecordScope.run(
            db,
            (tx) => EventWriter.excludeOccurrence(db, tx, id, occurrenceStart),
          );
    });

/// Puts a previously excluded occurrence back (R9.1 §21.2 — the Undo of
/// "delete this occurrence"). The inverse of [excludeEventOccurrenceProvider]:
/// the EXDATE is removed, so the next expansion renders the occurrence again.
final includeEventOccurrenceProvider =
    Provider<
      Future<void> Function({
        required int id,
        required DateTime occurrenceStart,
      })
    >((ref) {
      final db = ref.read(databaseProvider);
      return ({required int id, required DateTime occurrenceStart}) =>
          RecordScope.run(
            db,
            (tx) => EventWriter.includeOccurrence(db, tx, id, occurrenceStart),
          );
    });

final deletedEventsProvider = StreamProvider<List<Event>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.eventsDao.watchDeletedEvents();
});

final restoreEventProvider = Provider<Future<void> Function(int)>((ref) {
  final db = ref.read(databaseProvider);
  return (int id) =>
      RecordScope.run(db, (tx) => EventWriter.restore(db, tx, id));
});

final hardDeleteEventWithChildrenProvider =
    Provider<Future<void> Function(int)>((ref) {
      final db = ref.read(databaseProvider);
      return (int id) => RecordScope.run(
        db,
        (tx) => EventWriter.hardDeleteWithChildren(db, tx, id),
      );
    });

final emptyEventTrashProvider = Provider<Future<void> Function()>((ref) {
  final db = ref.read(databaseProvider);
  return () => RecordScope.run(db, (tx) => EventWriter.emptyTrash(db, tx));
});

final createCalendarProvider =
    Provider<Future<int> Function({required String name, String? color})>((
      ref,
    ) {
      final db = ref.read(databaseProvider);
      return ({required name, color}) async {
        final id = await db.calendarsDao.insertCalendar(
          CalendarsCompanion.insert(
            name: name,
            color: color != null ? Value(color) : const Value('#2563EB'),
          ),
        );
        // §23: a calendar is an entity other devices must receive, not a
        // local label that only travels once something references it.
        await SyncOutbox.enqueueUpsert(db, RecordType.calendar, id);
        return id;
      };
    });

final updateCalendarProvider =
    Provider<
      Future<void> Function({
        required int id,
        required String name,
        String? color,
      })
    >((ref) {
      final db = ref.read(databaseProvider);
      return ({required id, required name, color}) async {
        await db.calendarsDao.updateCalendar(
          id,
          CalendarsCompanion(
            name: Value(name),
            color: color != null ? Value(color) : const Value.absent(),
          ),
        );
        await SyncOutbox.enqueueUpsert(db, RecordType.calendar, id);
      };
    });

/// R9.1 §15.5 / §23: makes [id] the Default Calendar.
///
/// Exactly one row carries the flag. Clearing every other row first (rather
/// than toggling this one) keeps the invariant even if a device wrote several
/// — two defaults would make "which calendar does a new object land in?"
/// depend on row order again.
final setDefaultCalendarProvider = Provider<Future<void> Function(int)>((ref) {
  final db = ref.read(databaseProvider);
  return (int id) async {
    await RecordScope.run(db, (tx) async {
      final current = await (db.select(
        db.calendars,
      )..where((row) => row.id.equals(id))).getSingleOrNull();
      if (current == null) throw StateError('Calendar $id does not exist.');
      await (db.update(db.calendars)
            ..where((row) => row.isDefault.equals(true)))
          .write(const CalendarsCompanion(isDefault: Value(false)));
      await (db.update(db.calendars)..where((row) => row.id.equals(id))).write(
        const CalendarsCompanion(isDefault: Value(true)),
      );
      // Both rows changed: the previous default must lose the flag on the
      // other devices too, or two devices disagree about where a new object
      // lands.
      for (final row in await (db.select(db.calendars)).get()) {
        await SyncOutbox.enqueueUpsert(db, RecordType.calendar, row.id);
      }
    });
  };
});

/// Deletes a calendar and decides what happens to the rows that referenced it.
///
/// The column is a hard reference, so leaving rows behind would either fail the
/// delete or strand records in a calendar nobody can see. [moveContentsTo]
/// re-homes them; [deleteContents] moves them to the trash with the calendar.
///
/// Every row touched here is written through its writer, in one scope. A
/// re-home is a change to a synced record like any other: writing the column
/// directly would leave other devices holding the old calendar with no way to
/// learn about the move.
final deleteCalendarProvider =
    Provider<
      Future<void> Function(int id, {int? moveContentsTo, bool deleteContents})
    >((ref) {
      final db = ref.read(databaseProvider);
      return (
        int id, {
        int? moveContentsTo,
        bool deleteContents = false,
      }) async {
        final all = await (db.select(db.calendars)).get();
        if (all.length <= 1) {
          throw StateError('Cannot delete the only remaining calendar.');
        }
        final events = await (db.select(
          db.events,
        )..where((row) => row.calendarId.equals(id))).get();
        final todos = await (db.select(
          db.todos,
        )..where((row) => row.calendarId.equals(id))).get();

        if (moveContentsTo == null &&
            !deleteContents &&
            (events.isNotEmpty || todos.isNotEmpty)) {
          throw StateError('Calendar still holds records.');
        }

        await RecordScope.run(db, (tx) async {
          if (moveContentsTo != null) {
            for (final row in events) {
              await EventWriter.update(
                db,
                tx,
                row.id,
                EventsCompanion(calendarId: Value(moveContentsTo)),
              );
            }
            for (final row in todos) {
              await TodoWriter.updateTodo(
                db,
                tx,
                row.id,
                TodosCompanion(calendarId: Value(moveContentsTo)),
              );
            }
          } else if (deleteContents) {
            for (final row in events) {
              await EventWriter.softDelete(db, tx, row.id);
            }
            for (final row in todos) {
              await TodoWriter.softDelete(db, tx, row.id);
            }
          }

          // The tombstone needs the row's identity and rev, so capture it
          // before the row is gone.
          final tombstone = await SyncOutbox.captureDeletes(
            db,
            RecordType.calendar,
            [id],
          );
          await db.calendarsDao.deleteCalendar(id);
          await SyncOutbox.enqueueDeletes(db, tombstone);
        });
        // A default calendar that no longer exists leaves every new object
        // with no answer. Re-mark one of the survivors in the same flow, so
        // the invariant holds at every point a screen can observe it.
        final survivors = await (db.select(
          db.calendars,
        )..orderBy([(row) => OrderingTerm.asc(row.sortOrder)])).get();
        if (survivors.isNotEmpty && !survivors.any((row) => row.isDefault)) {
          await (db.update(db.calendars)
                ..where((row) => row.id.equals(survivors.first.id)))
              .write(const CalendarsCompanion(isDefault: Value(true)));
          await SyncOutbox.enqueueUpsert(
            db,
            RecordType.calendar,
            survivors.first.id,
          );
        }
      };
    });
