import 'package:drift/drift.dart';

@DataClassName('Calendar')
class Calendars extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get color => text().withDefault(const Constant('#2563EB'))();
  TextColumn get timezone => text().withDefault(const Constant('UTC'))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// R9.1 §23: the Default Calendar is a persisted, synced attribute of the
  /// calendar row — not "whichever calendar happens to be first".
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  TextColumn get syncId => text().nullable()();

  /// Server revision of the calendar record, the base for LWW pushes. 0 means
  /// "never acknowledged by the server" — the first push creates it.
  IntColumn get serverRev => integer().withDefault(const Constant(0))();
}
