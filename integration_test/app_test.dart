import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:dayspark/ui/r9/pages/todo_page.dart';
import 'package:dayspark/ui/r9/primitives.dart';
import 'package:dayspark/ui/r9/shell.dart';

/// Native UI flows for the R9.1 shell. These run the shipped shell, the real
/// provider graph and a real Drift database inside the native harness, so a
/// regression in wiring (not just in a widget's paint) fails CI.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'app_locale': 'zh',
      'theme_mode': 'light',
      'calendar_view_mode': 'week',
    });
    FlutterSecureStorage.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Personal',
            color: const Value('#5F7183'),
            isDefault: const Value(true),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const R9AppShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('shell switches between Today, To-dos and Calendar', (
    tester,
  ) async {
    await launch(tester);
    expect(find.byType(R9AppShell), findsOneWidget);

    await tester.tap(find.text('待办').last);
    await tester.pumpAndSettle();
    expect(find.byType(TodoPage), findsOneWidget);

    await tester.tap(find.text('日历').last);
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);

    await dispose(tester);
  });

  testWidgets('composer writes a real to-do and the Today list shows it', (
    tester,
  ) async {
    await launch(tester);

    // `composer.js` / R9.1 `.cbar`: the bar reads 记一件事……, not the old
    // "添加待办或日程" placeholder.
    await tester.tap(find.text('记一件事……'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '买牛奶');
    await tester.tap(find.text('创建待办').last);
    await tester.pumpAndSettle();

    final rows = await db.select(db.todos).get();
    expect(rows.map((row) => row.summary), contains('买牛奶'));

    // The saved to-do is reachable from its confirmation toast.
    expect(find.text('已添加：买牛奶'), findsOneWidget);
    await tester.tap(find.text('查看'));
    await tester.pumpAndSettle();
    expect(find.text('买牛奶'), findsWidgets);

    await dispose(tester);
  });

  testWidgets('checking a to-do writes COMPLETED through the real writer', (
    tester,
  ) async {
    await launch(tester);
    final id = await db
        .into(db.todos)
        .insert(
          TodosCompanion.insert(
            calendarId: (await db.select(db.calendars).get()).first.id,
            summary: '给花浇水',
            dueDate: Value(DateTime.now()),
          ),
        );
    await tester.pumpAndSettle();

    final check = find.byWidgetPredicate(
      (widget) => widget is R9Check && widget.semanticLabel == '完成 给花浇水',
    );
    expect(check, findsOneWidget);
    await tester.tap(check);
    await tester.pumpAndSettle();

    final row = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(row.status, 'COMPLETED');

    // The confirmation is actionable and bounded: its Undo is the only path
    // back to the pre-completion state.
    expect(find.text('撤销'), findsOneWidget);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    final reopened = await (db.select(
      db.todos,
    )..where((t) => t.id.equals(id))).getSingle();
    expect(reopened.status, 'NEEDS-ACTION');
    expect(reopened.completedAt, isNull);

    await dispose(tester);
  });
}
