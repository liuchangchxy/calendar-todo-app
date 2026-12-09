import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/widgets/attachment_list.dart';

Widget _app(AppDatabase db, {required int todoId}) => ProviderScope(
  overrides: [databaseProvider.overrideWithValue(db)],
  child: MaterialApp(
    localizationsDelegates: const [
      ...AppLocalizations.localizationsDelegates,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: Scaffold(
      body: AttachmentList(parentType: 'todo', parentId: todoId),
    ),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late int todoId;
  late int attachmentId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final calId = await db
        .into(db.calendars)
        .insert(CalendarsCompanion.insert(name: 'Test'));
    todoId = await db
        .into(db.todos)
        .insert(TodosCompanion.insert(calendarId: calId, summary: 'Task'));
    attachmentId = await db
        .into(db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            parentType: 'todo',
            parentId: todoId,
            filePath: '/tmp/report.pdf',
            fileName: 'report.pdf',
            fileSize: const Value(2048),
            mimeType: const Value('application/pdf'),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('a row names the file, its size and where the blob lives', (
    tester,
  ) async {
    await tester.pumpWidget(_app(db, todoId: todoId));
    await _settle(tester);

    expect(find.text('report.pdf'), findsOneWidget);
    // local-only until the upload lands: peers cannot fetch it yet.
    expect(find.textContaining('Not uploaded'), findsOneWidget);
    expect(find.textContaining('2.0 KB'), findsOneWidget);
    // §11.6: the row's removal is behind ⋯, not a bare ×.
    expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  testWidgets('removal is behind ⋯ and deletes the row', (tester) async {
    await tester.pumpWidget(_app(db, todoId: todoId));
    await _settle(tester);

    await tester.tap(find.byKey(ValueKey('attachment-more-$attachmentId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('attachment-remove-$attachmentId')));
    await _settle(tester);

    expect(await db.select(db.attachments).get(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}
