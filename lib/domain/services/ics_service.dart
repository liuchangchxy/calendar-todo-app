import 'dart:io';

import 'package:drift/drift.dart' show BooleanExpressionOperators, Value;
import 'package:enough_icalendar/enough_icalendar.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dayspark_recurrence/dayspark_recurrence.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../data/file_downloader.dart';
import '../../data/local/database/app_database.dart';
import '../records/record_scope.dart';
import '../records/todo_recurrence.dart';
import '../utils/due_semantics.dart';
import '../records/writers/event_writer.dart';
import '../records/writers/todo_writer.dart';
import 'ical/ical_converter.dart';

/// Delivers exported text to the browser instead of the file system. Injected
/// so the web branch can be exercised where `kIsWeb` is false.
typedef IcsWebDownloader = void Function({
  required String content,
  required String filename,
});

/// Import/export .ics files.
class IcsService {
  final AppDatabase _db;
  final IcalConverter _converter = IcalConverter();
  final bool _isWeb;
  final IcsWebDownloader _webDownloader;

  IcsService(this._db, {bool? isWeb, IcsWebDownloader? webDownloader})
    : _isWeb = isWeb ?? kIsWeb,
      _webDownloader = webDownloader ?? downloadFileWeb;

  /// Export all events from a calendar to a .ics file, or from all calendars when calendarId is null.
  Future<String> exportCalendar([int? calendarId]) async {
    final events = await (_db.select(_db.events)..where((t) {
      final notDeleted = t.deletedAt.isNull();
      if (calendarId != null) {
        return notDeleted & t.calendarId.equals(calendarId);
      }
      return notDeleted;
    })).get();
    final todos = await (_db.select(_db.todos)..where((t) {
      final notDeleted = t.deletedAt.isNull();
      if (calendarId != null) {
        return notDeleted & t.calendarId.equals(calendarId);
      }
      return notDeleted;
    })).get();

    final cal = VCalendar();
    cal.productId = '-//CalendarTodoApp//EN';
    cal.version = '2.0';

    for (final event in events) {
      final vevent = VEvent();
      // Events have no uid column since schema v8; synthesize a stable UID for export.
      vevent.uid = 'dayspark-event-${event.id}@dayspark';
      vevent.summary = event.summary;
      vevent.start = event.startDt;
      vevent.end = event.endDt;
      vevent.timeStamp = event.updatedAt;
      if (event.description != null) vevent.description = event.description;
      if (event.location != null) vevent.location = event.location;
      if (event.rrule != null && event.rrule!.isNotEmpty) {
        vevent.recurrenceRule = Recurrence.parse(event.rrule!);
      }
      cal.children.add(vevent);
    }

    for (final todo in todos) {
      final vtodo = VTodo();
      // Todos have no uid column since schema v8; synthesize a stable UID for export.
      vtodo.uid = 'dayspark-todo-${todo.id}@dayspark';
      vtodo.summary = todo.summary;
      vtodo.timeStamp = todo.updatedAt;
      final recurrence = TodoRecurrence.fromTodo(todo);
      final spec = recurrence.spec;
      if (todo.dueDate != null) {
        // §23: a date-only deadline must leave the row as a DATE (all-day),
        // never as a midnight instant every importer reads back as a real
        // 00:00 clock. A recurring series keeps its anchor's own kind.
        final deadlineHasClock = dueHasClock(
          todo.dueDate,
          explicit: todo.dueHasTime,
        );
        final seriesWithClock =
            spec != null &&
            spec.anchor.valueType == RecurrenceValueType.dateTime;
        if (seriesWithClock || deadlineHasClock) {
          final due = todo.dueDate!;
          // A series states its own zone; a standalone deadline is written in
          // the device zone, which is the only one the user ever saw.
          final zone = seriesWithClock
              ? spec.timeZone
              : tz.local.name;
          vtodo.setProperty(
            DateTimeProperty(
              'DUE;TZID=$zone:${_icsDateTime(LocalDateTime(due.year, due.month, due.day, due.hour, due.minute, due.second))}',
            ),
          );
        } else {
          vtodo.due = todo.dueDate;
        }
      }
      if (todo.startDate != null) vtodo.start = todo.startDate;
      if (todo.description != null) vtodo.description = todo.description;
      if (todo.priority > 0) vtodo.priorityInt = todo.priority;
      vtodo.status = _converter.mapTodoStatus(todo.status);
      if (todo.rrule != null && todo.rrule!.isNotEmpty) {
        vtodo.recurrenceRule = Recurrence.parse(todo.rrule!);
      }
      if (spec != null) {
        final anchor = spec.anchor.value;
        final propertyName = spec.anchor.source == RecurrenceAnchorSource.start
            ? 'DTSTART'
            : 'DUE';
        final property = anchor is LocalDate
            ? DateTimeProperty(
                '$propertyName;VALUE=DATE:${anchor.year.toString().padLeft(4, '0')}'
                '${anchor.month.toString().padLeft(2, '0')}'
                '${anchor.day.toString().padLeft(2, '0')}',
              )
            : DateTimeProperty(
                '$propertyName;TZID=${spec.timeZone}:${_icsDateTime(anchor as LocalDateTime)}',
              );
        vtodo.setProperty(property);
        vtodo.setProperty(TextProperty('RRULE:${spec.rule.canonical}'));
      }
      cal.children.add(vtodo);
    }

    return cal.toString();
  }

  /// Saves .ics content and returns a locator for it.
  ///
  /// Web has no application-documents directory, so asking path_provider
  /// there throws and the caller reported a failed export. On web the browser
  /// download is the delivery, and the returned value is the filename.
  Future<String> saveIcsToFile(String content, String filename) async {
    if (_isWeb) {
      _webDownloader(content: content, filename: filename);
      return filename;
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content);
    return file.path;
  }

  /// Import events/todos from an .ics string into a calendar.
  /// Parses a file into a preview without writing anything (§19.2).
  ///
  /// Preview and import share [IcsPreview.counts]; both use the same parser
  /// on the same content, so what the user approves is what gets written.
  Future<IcsPreview> previewIcs(
    String icsContent,
    int calendarId,
  ) async {
    final component = VComponent.parse(icsContent);
    if (component is! VCalendar) {
      throw FormatException('Not a valid VCALENDAR');
    }
    var events = 0;
    var todos = 0;
    var duplicates = 0;
    var failed = 0;
    final failures = <IcsFailure>[];
    for (final child in component.children) {
      if (child is VEvent) {
        try {
          final childCal = VCalendar()
            ..productId = '-//CalendarTodoApp//EN'
            ..children.add(child);
          final companion = _converter.icalToEventCompanion(
            childCal.toString(),
            calendarId,
          );
          events++;
          if (await _isDuplicateEvent(companion)) duplicates++;
        } catch (e) {
          failed++;
          failures.add(IcsFailure(_labelOf(child), e.toString()));
        }
      } else if (child is VTodo) {
        try {
          final childCal = VCalendar()
            ..productId = '-//CalendarTodoApp//EN'
            ..children.add(child);
          final companion = _converter.icalToTodoCompanion(
            childCal.toString(),
            calendarId,
          );
          todos++;
          if (await _isDuplicateTodo(companion)) duplicates++;
        } catch (e) {
          failed++;
          failures.add(IcsFailure(_labelOf(child), e.toString()));
        }
      }
    }
    return IcsPreview(
      events: events,
      todos: todos,
      duplicates: duplicates,
      failed: failed,
      failures: failures,
    );
  }

  String _labelOf(VComponent child) {
    final summary = child.getProperty<Property>('SUMMARY');
    final uid = child.getProperty<Property>('UID');
    final text = summary?.value;
    if (text is String && text.isNotEmpty) return text;
    final id = uid?.value;
    return id is String && id.isNotEmpty ? id : '(untitled)';
  }

  Future<bool> _isDuplicateEvent(EventsCompanion data) async {
    final uid = data.icsUid.value;
    if (uid == null || uid.isEmpty) return false;
    return (await (_db.select(
      _db.events,
    )..where((e) => e.icsUid.equals(uid))).getSingleOrNull()) != null;
  }

  Future<bool> _isDuplicateTodo(TodosCompanion data) async {
    final uid = data.icsUid.value;
    if (uid == null || uid.isEmpty) return false;
    return (await (_db.select(
      _db.todos,
    )..where((t) => t.icsUid.equals(uid))).getSingleOrNull()) != null;
  }

  /// §19.2: duplicate means "already on this device" — same UID. The result
  /// distinguishes imported from skipped instead of counting an upsert as new,
  /// and a partial failure names each failing row, not just a total.
  Future<IcsImportResult> importIcs(
    String icsContent,
    int calendarId,
  ) async {
    final component = VComponent.parse(icsContent);
    if (component is! VCalendar) {
      throw FormatException('Not a valid VCALENDAR');
    }

    var events = 0;
    var todos = 0;
    var duplicates = 0;
    var failed = 0;
    final failures = <IcsFailure>[];
    await RecordScope.run(_db, (tx) async {
      for (final child in component.children) {
        if (child is VEvent) {
          try {
            final childCal = VCalendar()
              ..productId = '-//CalendarTodoApp//EN'
              ..children.add(child);
            final companion = _converter.icalToEventCompanion(
              childCal.toString(),
              calendarId,
            );
            if (await _isDuplicateEvent(companion)) {
              duplicates++;
              continue;
            }
            await EventWriter.importRow(_db, tx, companion);
            events++;
          } catch (e) {
            failed++;
            failures.add(IcsFailure(_labelOf(child), e.toString()));
          }
        } else if (child is VTodo) {
          try {
            final childCal = VCalendar()
              ..productId = '-//CalendarTodoApp//EN'
              ..children.add(child);
            var companion = _converter.icalToTodoCompanion(
              childCal.toString(),
              calendarId,
            );
            final import = _recurrenceFromIcs(child, component);
            if (import != null) {
              companion = companion.copyWith(
                rrule: Value(import.rule),
                startDate: import.startDate == null
                    ? const Value.absent()
                    : Value(import.startDate),
                dueDate: import.dueDate == null
                    ? const Value.absent()
                    : Value(import.dueDate),
              );
            }
            if (await _isDuplicateTodo(companion)) {
              duplicates++;
              continue;
            }
            await TodoWriter.importRow(
              _db,
              tx,
              companion,
              recurrenceSpec: import?.spec,
              recurrenceEvidence: import?.evidence,
            );
            todos++;
          } catch (e) {
            failed++;
            failures.add(IcsFailure(_labelOf(child), e.toString()));
          }
        }
      }
    });
    return IcsImportResult(
      events: events,
      todos: todos,
      duplicates: duplicates,
      failed: failed,
      failures: failures,
    );
  }

  Future<({int events, int todos, int failed})> importIcsDetailed(
    String icsContent,
    int calendarId,
  ) async {
    final component = VComponent.parse(icsContent);
    if (component is! VCalendar) {
      throw FormatException('Not a valid VCALENDAR');
    }

    var events = 0;
    var todos = 0;
    var failed = 0;

    // 一批导入 = 一个事务 = 一个事件批；畸形行在 catch 里记录 failed 计数，不登记
    // （没落库的行不该让派生态去重读）。
    await RecordScope.run(_db, (tx) async {
      for (final child in component.children) {
        if (child is VEvent) {
          try {
            final childCal = VCalendar();
            childCal.productId = '-//CalendarTodoApp//EN';
            childCal.children.add(child);
            final companion = _converter.icalToEventCompanion(
              childCal.toString(),
              calendarId,
            );
            await EventWriter.importRow(_db, tx, companion);
            events++;
          } catch (e) {
            failed++;
            debugPrint('ics: VEVENT insert error: $e');
          }
        } else if (child is VTodo) {
          try {
            final childCal = VCalendar();
            childCal.productId = '-//CalendarTodoApp//EN';
            childCal.children.add(child);
            var companion = _converter.icalToTodoCompanion(
              childCal.toString(),
              calendarId,
            );
            final import = _recurrenceFromIcs(child, component);
            if (import != null) {
              companion = companion.copyWith(
                rrule: Value(import.rule),
                startDate: import.startDate == null
                    ? const Value.absent()
                    : Value(import.startDate),
                dueDate: import.dueDate == null
                    ? const Value.absent()
                    : Value(import.dueDate),
              );
            }
            await TodoWriter.importRow(
              _db,
              tx,
              companion,
              recurrenceSpec: import?.spec,
              recurrenceEvidence: import?.evidence,
            );
            todos++;
          } catch (e) {
            failed++;
            debugPrint('ics: VTODO insert error: $e');
          }
        }
      }
    });

    return (events: events, todos: todos, failed: failed);
  }

  _IcsTodoRecurrence? _recurrenceFromIcs(VTodo todo, VCalendar sourceCalendar) {
    final rule = todo.getProperty<Property>('RRULE');
    if (rule == null) return null;
    final start = todo.getProperty<Property>('DTSTART');
    final due = todo.getProperty<Property>('DUE');
    final anchorProperty = start ?? due;
    final hasVTimezone = sourceCalendar.children.any(
      (child) => child is VTimezone,
    );
    if (anchorProperty == null) {
      return _legacyTodo(
        rule.textValue,
        start,
        due,
        hasVTimezone: hasVTimezone,
      );
    }

    final valueType = anchorProperty.parameters['VALUE']?.textValue;
    final isDate = valueType?.toUpperCase() == 'DATE';
    final raw = anchorProperty.textValue;
    final rawTzid = anchorProperty.parameters['TZID']?.textValue;
    final RecurrenceLocalValue anchor;
    try {
      if (isDate) {
        if (!RegExp(r'^\d{8}$').hasMatch(raw)) {
          return _legacyTodo(
            rule.textValue,
            start,
            due,
            hasVTimezone: hasVTimezone,
          );
        }
        anchor = LocalDate(
          int.parse(raw.substring(0, 4)),
          int.parse(raw.substring(4, 6)),
          int.parse(raw.substring(6, 8)),
        );
      } else {
        final wall = raw.endsWith('Z') ? raw.substring(0, raw.length - 1) : raw;
        if (!RegExp(r'^\d{8}T\d{6}$').hasMatch(wall)) {
          return _legacyTodo(
            rule.textValue,
            start,
            due,
            hasVTimezone: hasVTimezone,
          );
        }
        anchor = LocalDateTime(
          int.parse(wall.substring(0, 4)),
          int.parse(wall.substring(4, 6)),
          int.parse(wall.substring(6, 8)),
          int.parse(wall.substring(9, 11)),
          int.parse(wall.substring(11, 13)),
          int.parse(wall.substring(13, 15)),
        );
      }
      final zone = rawTzid;
      if (!isDate && (zone == null || raw.endsWith('Z'))) {
        return _legacyTodo(
          rule.textValue,
          start,
          due,
          hasVTimezone: hasVTimezone,
        );
      }
      if (!isDate && zone != null) {
        final matchingTimezone = _matchingTimezone(sourceCalendar, zone);
        if (matchingTimezone != null) {
          return _legacyTodo(
            rule.textValue,
            start,
            due,
            semantic: _vTimezoneSemantic(matchingTimezone, zone),
            hasVTimezone: true,
          );
        }
      }
      final spec = RecurrenceSpec.parse(
        anchor: RecurrenceAnchor(
          source: start != null
              ? RecurrenceAnchorSource.start
              : RecurrenceAnchorSource.due,
          value: anchor,
        ),
        // DATE values have no instant; a TZID parameter cannot affect their
        // identity or make a VTIMEZONE definition relevant to expansion.
        timeZone: isDate ? 'Etc/UTC' : zone!,
        rrule: rule.textValue,
      );
      TodoRecurrence.known(spec, revision: 1);
      final projection = anchor is LocalDate
          ? DateTime(anchor.year, anchor.month, anchor.day)
          : DateTime(
              (anchor as LocalDateTime).year,
              anchor.month,
              anchor.day,
              anchor.hour,
              anchor.minute,
              anchor.second,
            );
      return _IcsTodoRecurrence(
        rule.textValue,
        spec: spec,
        startDate: start == null ? null : projection,
        dueDate: due == null ? null : _dateProjection(due),
      );
    } on Object {
      return _legacyTodo(
        rule.textValue,
        start,
        due,
        hasVTimezone: hasVTimezone,
      );
    }
  }

  VTimezone? _matchingTimezone(VCalendar calendar, String tzid) {
    for (final child in calendar.children) {
      if (child is VTimezone && child.timezoneId == tzid) return child;
    }
    return null;
  }

  String _vTimezoneSemantic(VTimezone timezone, String tzid) {
    if (!_isKnownIanaZone(tzid)) return 'unknownTzid';
    final location = tz.getLocation(tzid);
    final ianaOffsets = location.zones
        .map((zone) => zone.offset.inMinutes)
        .toSet();
    for (final phase in timezone.children) {
      if (phase is! VTimezonePhase) return 'vtimezoneUnsupported';
      final declaredOffsets = [phase.from, phase.to].map((offset) {
        final sign = offset.offsetHour < 0 ? -1 : 1;
        return offset.offsetHour * 60 + sign * offset.offsetMinute;
      });
      if (declaredOffsets.any((offset) => !ianaOffsets.contains(offset))) {
        return 'vtimezoneConflict';
      }
    }
    // Matching offset values do not establish equivalent transition rules.
    return 'vtimezoneUnsupported';
  }

  _IcsTodoRecurrence _legacyTodo(
    String rule,
    Property? start,
    Property? due, {
    String? semantic,
    bool hasVTimezone = false,
  }) {
    final anchor = start ?? due;
    final rawTzid = anchor?.parameters['TZID']?.textValue;
    final rawValue = anchor?.textValue ?? '';
    var inferredSemantic = semantic ?? 'unknown';
    if (semantic == null && anchor != null) {
      final isDate =
          anchor.parameters['VALUE']?.textValue.toUpperCase() == 'DATE';
      if (!isDate && rawValue.endsWith('Z')) {
        inferredSemantic = 'utcInstant';
      } else if (!isDate && rawTzid == null) {
        inferredSemantic = 'floating';
      } else if (rawTzid != null && !_isKnownIanaZone(rawTzid)) {
        inferredSemantic = 'unknownTzid';
      } else {
        final valueType = isDate
            ? RecurrenceValueType.date
            : RecurrenceValueType.dateTime;
        try {
          ValidatedRRule.parse(
            rule.startsWith('RRULE:') ? rule.substring(6) : rule,
            valueType: valueType,
          );
        } on RecurrenceRuleException {
          inferredSemantic = 'unsupportedRrule';
        }
      }
    }
    return _IcsTodoRecurrence.legacy(
      rule,
      startDate: start == null ? null : _dateProjection(start),
      dueDate: due == null ? null : _dateProjection(due),
      evidence: LegacyRecurrenceEvidence(
        source: 'ics',
        timeSemantic: inferredSemantic,
        rawTzid: rawTzid,
        hasVTimezone: hasVTimezone,
      ),
    );
  }

  bool _isKnownIanaZone(String zone) {
    ensureTodoRecurrenceTimeZonesInitialized();
    try {
      tz.getLocation(zone);
      return true;
    } on Object {
      return false;
    }
  }

  DateTime? _dateProjection(Property property) {
    final raw = property.textValue;
    final isDate =
        property.parameters['VALUE']?.textValue.toUpperCase() == 'DATE';
    final wall = raw.endsWith('Z') ? raw.substring(0, raw.length - 1) : raw;
    if (isDate && RegExp(r'^\d{8}$').hasMatch(wall)) {
      return DateTime(
        int.parse(wall.substring(0, 4)),
        int.parse(wall.substring(4, 6)),
        int.parse(wall.substring(6, 8)),
      );
    }
    if (RegExp(r'^\d{8}T\d{6}$').hasMatch(wall)) {
      return DateTime(
        int.parse(wall.substring(0, 4)),
        int.parse(wall.substring(4, 6)),
        int.parse(wall.substring(6, 8)),
        int.parse(wall.substring(9, 11)),
        int.parse(wall.substring(11, 13)),
        int.parse(wall.substring(13, 15)),
      );
    }
    return null;
  }
}

String _icsDateTime(LocalDateTime value) =>
    '${value.year.toString().padLeft(4, '0')}'
    '${value.month.toString().padLeft(2, '0')}'
    '${value.day.toString().padLeft(2, '0')}T'
    '${value.hour.toString().padLeft(2, '0')}'
    '${value.minute.toString().padLeft(2, '0')}'
    '${value.second.toString().padLeft(2, '0')}';

final class _IcsTodoRecurrence {
  const _IcsTodoRecurrence(
    this.rule, {
    this.spec,
    this.startDate,
    this.dueDate,
    this.evidence,
  });

  factory _IcsTodoRecurrence.legacy(
    String rule, {
    DateTime? startDate,
    DateTime? dueDate,
    LegacyRecurrenceEvidence? evidence,
  }) => _IcsTodoRecurrence(
    rule,
    startDate: startDate,
    dueDate: dueDate,
    evidence: evidence,
  );

  final String rule;
  final RecurrenceSpec? spec;
  final DateTime? startDate;
  final DateTime? dueDate;
  final LegacyRecurrenceEvidence? evidence;
}

/// §19.2: what the preview promises, counted with the same parser the import
/// uses. [duplicates] are rows already on this device (same UID); they will be
/// skipped rather than copied a second time.
class IcsPreview {
  const IcsPreview({
    required this.events,
    required this.todos,
    required this.duplicates,
    required this.failed,
    required this.failures,
  });

  final int events;
  final int todos;
  final int duplicates;
  final int failed;
  final List<IcsFailure> failures;

  int get total => events + todos;
}

/// One row the parser could not read, named so a partial failure can say
/// which item failed instead of only how many.
class IcsFailure {
  const IcsFailure(this.label, this.reason);
  final String label;
  final String reason;
}

/// What the import actually did, including skipped duplicates and each failure.
class IcsImportResult {
  const IcsImportResult({
    required this.events,
    required this.todos,
    required this.duplicates,
    required this.failed,
    required this.failures,
  });

  final int events;
  final int todos;
  final int duplicates;
  final int failed;
  final List<IcsFailure> failures;

  int get imported => events + todos;
}
