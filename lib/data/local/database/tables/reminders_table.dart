import 'package:drift/drift.dart';

@DataClassName('Reminder')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get parentType => text()();
  IntColumn get parentId => integer()();
  DateTimeColumn get triggerTime => dateTime()();

  /// The rule, not the instant: how far before the parent's reference time
  /// this reminder fires. The reminder "fires 1 hour before the due date", so
  /// moving the due date moves the projection without editing the rule.
  ///
  /// Null on rows that predate the column (the v20 migration backfills them
  /// from `reference − trigger_time`) and on rows whose parent has no
  /// reference time (nothing to be relative to).
  IntColumn get offsetSeconds => integer().nullable()();
  BoolColumn get isTriggered => boolean().withDefault(const Constant(false))();
  TextColumn get syncId => text().nullable()();
  TextColumn get parentSyncId => text().nullable()();
  IntColumn get serverRev => integer().withDefault(const Constant(0))();
}
