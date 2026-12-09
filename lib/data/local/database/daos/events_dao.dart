import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/events_table.dart';
import '../tables/event_tags_table.dart';
import '../tables/tags_table.dart';
import '../tables/calendars_table.dart';
import '../../../../domain/services/search_relevance.dart';
import '../tables/reminders_table.dart';
import '../tables/attachments_table.dart';

part 'events_dao.g.dart';

@DriftAccessor(tables: [Events, EventTags, Reminders, Attachments, Tags, Calendars])
class EventsDao extends DatabaseAccessor<AppDatabase> with _$EventsDaoMixin {
  EventsDao(super.db);

  Stream<List<Event>> watchByDateRange(DateTime start, DateTime end) {
    return (select(events)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.startDt.isSmallerThanValue(end) &
                t.endDt.isBiggerThanValue(start),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.startDt)]))
        .watch();
  }

  Stream<List<Event>> watchEventCandidates(DateTime start, DateTime end) {
    return (select(events)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                ((t.startDt.isSmallerThanValue(end) &
                        t.endDt.isBiggerThanValue(start)) |
                    (t.rrule.isNotNull() & t.rrule.isNotValue(''))),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.startDt)]))
        .watch();
  }

  Future<List<Event>> getEventCandidates(DateTime start, DateTime end) {
    return (select(events)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                ((t.startDt.isSmallerThanValue(end) &
                        t.endDt.isBiggerThanValue(start)) |
                    (t.rrule.isNotNull() & t.rrule.isNotValue(''))),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.startDt)]))
        .get();
  }

  Future<void> upsert(Event entry) {
    return into(events).insertOnConflictUpdate(entry);
  }

  /// §14.2/§14.3: event title, notes, location, tag name and calendar name
  /// all match; relevance runs exact title → prefix → contains → tag/calendar
  /// → location → notes, then the nearest start within a tier.
  Future<List<Event>> searchEvents(
    String query, {
    int limit = 100,
    int offset = 0,
  }) {
    final pattern = SearchPattern(query);
    if (pattern.needle.isEmpty) return Future.value(const <Event>[]);
    final summary = events.summary.lower();
    final notes = events.description.lower();
    final location = events.location.lower();
    final tagHit = existsQuery(
      select(eventTags).join([
        innerJoin(tags, tags.id.equalsExp(eventTags.tagId)),
      ])..where(
        eventTags.eventId.equalsExp(events.id) &
            tags.name.lower().like(pattern.contains, escapeChar: kSearchLikeEscape),
      ),
    );
    final calendarHit = existsQuery(
      select(calendars)..where(
        (c) =>
            events.calendarId.equalsExp(c.id) &
            c.name.lower().like(
              pattern.contains,
              escapeChar: kSearchLikeEscape,
            ),
      ),
    );
    var rank = const Variable(SearchTier.notes).iif(
      notes.like(pattern.contains, escapeChar: kSearchLikeEscape),
      const Variable(SearchTier.none),
    );
    rank = const Variable(SearchTier.location).iif(
      location.like(pattern.contains, escapeChar: kSearchLikeEscape),
      rank,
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
    return (select(events)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                (summary.like(pattern.contains, escapeChar: kSearchLikeEscape) |
                    notes.like(pattern.contains, escapeChar: kSearchLikeEscape) |
                    location.like(pattern.contains, escapeChar: kSearchLikeEscape) |
                    tagHit |
                    calendarHit),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(rank),
            (t) => OrderingTerm.asc(t.startDt),
            (t) => OrderingTerm.desc(t.updatedAt),
          ])
          ..limit(limit, offset: offset))
        .get();
  }

  Stream<List<Event>> watchDeletedEvents() {
    return (select(events)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.deletedAt)]))
        .watch();
  }

  Future<void> restoreEvent(int id) {
    return (update(events)..where((t) => t.id.equals(id))).write(
      EventsCompanion(
        // Value(null) is required: absent columns are skipped on update.
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> hardDeleteEventWithChildren(int id) async {
    await transaction(() async {
      // Child tables first: event_tags references events by FK.
      await (delete(eventTags)..where((t) => t.eventId.equals(id))).go();
      await (delete(
        attachments,
      )..where((t) => t.parentType.equals('event') & t.parentId.equals(id)))
          .go();
      await (delete(
        reminders,
      )..where((t) => t.parentType.equals('event') & t.parentId.equals(id)))
          .go();
      await (delete(events)..where((t) => t.id.equals(id))).go();
    });
  }

  Future<void> emptyEventTrash() async {
    final deleted =
        await (select(events)..where((t) => t.deletedAt.isNotNull())).get();
    final ids = deleted.map((e) => e.id).toList();
    if (ids.isEmpty) return;
    await transaction(() async {
      await (delete(eventTags)..where((t) => t.eventId.isIn(ids))).go();
      await (delete(
        attachments,
      )..where((t) => t.parentType.equals('event') & t.parentId.isIn(ids)))
          .go();
      await (delete(
        reminders,
      )..where((t) => t.parentType.equals('event') & t.parentId.isIn(ids)))
          .go();
      await (delete(events)..where((t) => t.id.isIn(ids))).go();
    });
  }
}
