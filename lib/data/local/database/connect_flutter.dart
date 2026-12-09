import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

/// Opens a Drift database connection using Flutter's native SQLite plugin.
///
/// This function has a transitive dependency on `dart:ui` via `drift_flutter`,
/// so it must NOT be imported by the CLI (`bin/dayspark.dart`).
/// The CLI uses [AppDatabase.forFile] instead, which creates a pure-Dart
/// connection via [NativeDatabase].
QueryExecutor openFlutterDatabase() {
  return driftDatabase(
    name: 'calendar_todo',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
    // The UI isolate and an OS background isolate (WorkManager /
    // BGAppRefreshTask) can legitimately hold this file open at the same
    // time. WAL lets a background reader see committed rows without
    // blocking the UI writer, and the busy timeout turns the remaining
    // cross-process write overlap into a short wait instead of an
    // immediate SQLITE_BUSY failure. `shareAcrossIsolates` cannot help
    // here: the background engine is a separate process/engine.
    native: DriftNativeOptions(
      setup: (rawDb) {
        rawDb
          ..execute('PRAGMA journal_mode = WAL;')
          ..execute('PRAGMA busy_timeout = 5000;');
      },
    ),
  );
}
