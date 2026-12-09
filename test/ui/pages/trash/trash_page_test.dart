import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/providers/todos_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/ui/pages/trash/trash_page.dart';
import 'package:drift/native.dart';

void main() {
  testWidgets('DS-020: 回收站逐条永久删除并在确认后真正触发删除', (tester) async {
    int? deletedTodoId;
    int? deletedEventId;

    final testTodo = Todo(
      id: 42,
      summary: '测试废弃待办',
      calendarId: 1,
      status: 'NEEDS_ACTION',
      priority: 0,
      percentComplete: 0,
      recurrenceRevision: 0,
      sortOrder: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    final testEvent = Event(
      id: 99,
      calendarId: 1,
      summary: '测试废弃事件',
      startDt: DateTime.now(),
      endDt: DateTime.now().add(const Duration(hours: 1)),
      isAllDay: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deletedTodosProvider.overrideWith((ref) => Stream.value([testTodo])),
          deletedEventsProvider.overrideWith(
            (ref) => Stream.value([testEvent]),
          ),
          permanentDeleteTodoProvider.overrideWithValue((id) async {
            deletedTodoId = id;
          }),
          hardDeleteEventWithChildrenProvider.overrideWithValue((id) async {
            deletedEventId = id;
          }),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrashPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('测试废弃待办'), findsOneWidget);
    expect(find.text('测试废弃事件'), findsOneWidget);

    // 1. 每行自带的删除按钮（不再用左滑：桌面上一次误拖就是不可逆删除）
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('trash-todo-42')),
        matching: find.byIcon(CupertinoIcons.delete),
      ),
    );
    await tester.pumpAndSettle();

    // 弹窗确认对话框
    expect(find.byType(DsDialog), findsOneWidget);
    // 点击确认删除按钮（DsButton）
    await tester.tap(find.widgetWithText(DsButton, '永久删除'));
    await tester.pumpAndSettle();

    expect(deletedTodoId, 42);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('trash-event-99')),
        matching: find.byIcon(CupertinoIcons.delete),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DsDialog), findsOneWidget);
    await tester.tap(find.widgetWithText(DsButton, '永久删除'));
    await tester.pumpAndSettle();

    expect(deletedEventId, 99);
  });

  testWidgets('a failed restore reports the error and re-enables the row', (
    tester,
  ) async {
    final testTodo = Todo(
      id: 42,
      summary: '测试废弃待办',
      calendarId: 1,
      status: 'NEEDS_ACTION',
      priority: 0,
      percentComplete: 0,
      recurrenceRevision: 0,
      sortOrder: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deletedTodosProvider.overrideWith((ref) => Stream.value([testTodo])),
          deletedEventsProvider.overrideWith((ref) => Stream.value([])),
          restoreTodoProvider.overrideWithValue(
            (id) async => throw Exception('restore failed'),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrashPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(DsButton, '恢复'));
    await tester.pumpAndSettle();

    expect(find.text('出错了，请重试。'), findsOneWidget);
    final restoreButton = tester.widget<DsButton>(
      find.widgetWithText(DsButton, '恢复'),
    );
    expect(
      restoreButton.onPressed,
      isNotNull,
      reason: 'a failed restore must not leave the button dead',
    );
  });

  testWidgets('empty-trash confirmation includes the item count', (
    tester,
  ) async {
    final testTodo = Todo(
      id: 42,
      summary: '测试废弃待办',
      calendarId: 1,
      status: 'NEEDS_ACTION',
      priority: 0,
      percentComplete: 0,
      recurrenceRevision: 0,
      sortOrder: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );
    final testEvent = Event(
      id: 99,
      calendarId: 1,
      summary: '测试废弃事件',
      startDt: DateTime.now(),
      endDt: DateTime.now().add(const Duration(hours: 1)),
      isAllDay: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deletedTodosProvider.overrideWith((ref) => Stream.value([testTodo])),
          deletedEventsProvider.overrideWith(
            (ref) => Stream.value([testEvent]),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrashPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(DsButton, '清空回收站'));
    await tester.pumpAndSettle();

    expect(find.textContaining('2 项'), findsOneWidget);
  });
  testWidgets('restore refuses to bypass the calendar check when it times out', (
    tester,
  ) async {
    int? restoredId;
    final testTodo = Todo(
      id: 7,
      summary: '孤儿待办',
      calendarId: 3,
      status: 'NEEDS_ACTION',
      priority: 0,
      percentComplete: 0,
      recurrenceRevision: 0,
      sortOrder: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
          deletedTodosProvider.overrideWith((ref) => Stream.value([testTodo])),
          deletedEventsProvider.overrideWith((ref) => Stream.value([])),
          calendarsProvider.overrideWith((ref) => Stream.value(const [])),
          // The calendar read hangs forever. The guard must not treat that as
          // "the calendar is fine"; it must not restore behind the user's
          // back, and the row must report that it could not verify.
          trashCalendarCheckProvider.overrideWithValue(
            (db, calendarId) => Completer<bool>().future,
          ),
          restoreTodoProvider.overrideWithValue(
            (id) async => restoredId = id,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrashPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(DsButton, '恢复'));
    // The bounded read expires; the restore must be reported as failed.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(restoredId, isNull, reason: 'an unverified calendar is not a licence');
    expect(find.text('出错了，请重试。'), findsOneWidget);
  });

  testWidgets('restore refuses to bypass the calendar check when it throws', (
    tester,
  ) async {
    int? restoredId;
    final testTodo = Todo(
      id: 8,
      summary: '孤儿待办',
      calendarId: 3,
      status: 'NEEDS_ACTION',
      priority: 0,
      percentComplete: 0,
      recurrenceRevision: 0,
      sortOrder: 0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      deletedAt: DateTime.now(),
      serverRev: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
          deletedTodosProvider.overrideWith((ref) => Stream.value([testTodo])),
          deletedEventsProvider.overrideWith((ref) => Stream.value([])),
          calendarsProvider.overrideWith((ref) => Stream.value(const [])),
          trashCalendarCheckProvider.overrideWithValue(
            (db, calendarId) async => throw StateError('read failed'),
          ),
          restoreTodoProvider.overrideWithValue(
            (id) async => restoredId = id,
          ),
        ],
        child: const MaterialApp(
          locale: Locale('zh'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: TrashPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(DsButton, '恢复'));
    await tester.pumpAndSettle();

    expect(restoredId, isNull, reason: 'a failed read must not restore either');
    expect(find.text('出错了，请重试。'), findsOneWidget);
  });

}
