import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/models/calendar_event_adapter.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/domain/providers/events_provider.dart';
import 'package:dayspark/domain/utils/recurring_event_helper.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/design/ds.dart';
import 'package:dayspark/ui/pages/event/event_detail_page.dart';
import 'package:dayspark/ui/pages/event/event_form_page.dart';
import 'package:dayspark/ui/widgets/schedule/repeat_editor.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
}

Widget _app(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late CalendaEventAdapter event;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final calendarId = (await db.select(db.calendars).get()).single.id;
    final id = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'Planning',
            startDt: DateTime(2026, 11, 15, 9),
            endDt: DateTime(2026, 11, 15, 10),
          ),
        );
    event = CalendaEventAdapter.fromDrift(
      await (db.select(db.events)..where((row) => row.id.equals(id))).getSingle(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('a failed live read shows retry instead of a spinner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        EventDetailPage(event: event),
        overrides: [
          databaseProvider.overrideWithValue(db),
          liveEventProvider(event.drifId).overrideWith(
            (ref) =>
                Stream<CalendaEventAdapter?>.error(StateError('load failed')),
          ),
        ],
      ),
    );
    await _settle(tester);

    expect(find.text('Something went wrong. Please try again.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await _unmount(tester);
  });

  testWidgets('a failed detail delete keeps the page and re-enables delete', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var attempts = 0;

    await tester.pumpWidget(
      _app(
        EventDetailPage(event: event),
        overrides: [
          databaseProvider.overrideWithValue(db),
          deleteEventProvider.overrideWithValue((id) async {
            attempts++;
            throw StateError('delete failed');
          }),
        ],
      ),
    );
    await _settle(tester);

    // R9.1 §12.2 / §13.4: detail is the editor; whole-series delete is a ⋯
    // action with an Undo, not a confirmation sheet. A failed write keeps the
    // page and the menu usable.
    await tester.tap(find.byKey(const ValueKey('event-detail-more')));
    await _settle(tester);
    await tester.tap(find.text('Move to Trash'));
    await _settle(tester);

    expect(attempts, 1);
    expect(find.text("That didn't work. Please try again."), findsOneWidget);
    expect(find.byKey(const ValueKey('event-detail-title')), findsOneWidget);
    expect(find.byType(DsDialog), findsNothing,
        reason: 'moving to Trash is undone, not confirmed');
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 5));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('event-detail-more')));
    await _settle(tester);
    await tester.tap(find.text('Move to Trash'));
    await _settle(tester);
    expect(attempts, 2, reason: 'the second open writes again');
    await _unmount(tester);
  });

  testWidgets('a failed form delete keeps the form and re-enables delete', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var attempts = 0;

    await tester.pumpWidget(
      _app(
        EventFormPage(event: event),
        overrides: [
          databaseProvider.overrideWithValue(db),
          deleteEventProvider.overrideWithValue((id) async {
            attempts++;
            throw StateError('delete failed');
          }),
        ],
      ),
    );
    await _settle(tester);

    await tester.tap(find.byTooltip('Move to Trash'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(DsButton, 'Move to Trash'));
    await _settle(tester);

    expect(attempts, 1);
    expect(find.byType(EventFormPage), findsOneWidget);
    expect(find.text("That didn't work. Please try again."), findsOneWidget);

    await tester.tap(find.byTooltip('Move to Trash'));
    await _settle(tester);
    expect(find.byType(DsDialog), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('detail shows reminders and always opens the shared picker', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        EventDetailPage(event: event),
        overrides: [databaseProvider.overrideWithValue(db)],
      ),
    );
    await _settle(tester);

    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Add Reminder'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('calendar-picker')));
    await _settle(tester);

    // One calendar is still a calendar question; creating another is offered.
    expect(find.text('Personal'), findsWidgets);
    expect(find.text('+ New calendar'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the tags block always offers a way to add one', (tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // R9.1 §12.3: an event with no tags must still show "+ 添加标签"; hiding the
    // whole block removed the only entry point for adding one.
    await tester.pumpWidget(
      _app(
        EventDetailPage(event: event),
        overrides: [databaseProvider.overrideWithValue(db)],
      ),
    );
    await _settle(tester);

    expect(find.text('Tags'), findsWidgets);
    expect(find.text('Add tag'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('event-detail-add-tag')));
    await _settle(tester);
    // No tags exist yet: the sheet offers the real create-tag route.
    expect(find.text('Create Tag'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('the detail footer offers no second edit page', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // R9.1 §12.2: Event Detail is the editor; there is no bottom 编辑 button.
    await tester.pumpWidget(
      _app(
        EventDetailPage(event: event),
        overrides: [databaseProvider.overrideWithValue(db)],
      ),
    );
    await _settle(tester);

    expect(find.widgetWithText(DsButton, 'Edit'), findsNothing);
    expect(find.text('Open in calendar'), findsOneWidget);
    expect(find.byKey(const ValueKey('event-detail-more')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('a recurring occurrence is read-only and can switch scope', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calendarId = (await db.select(db.calendars).get()).single.id;
    final id = await db
        .into(db.events)
        .insert(
          EventsCompanion.insert(
            calendarId: calendarId,
            summary: 'Standup',
            startDt: DateTime(2026, 11, 2, 9),
            endDt: DateTime(2026, 11, 2, 9, 30),
            rrule: const Value('RRULE:FREQ=DAILY;COUNT=5'),
          ),
        );
    final rows = await db.select(db.events).get();
    final occurrence = expandRecurringEvents(
      rows,
      before: DateTime(2026, 11, 1),
      after: DateTime(2026, 11, 10),
    ).firstWhere((row) => row.drifId == id && row.occurrenceStart != null);

    await tester.pumpWidget(
      _app(
        EventDetailPage(event: occurrence),
        overrides: [databaseProvider.overrideWithValue(db)],
      ),
    );
    await _settle(tester);

    // §13.3: the occurrence's own start is shown, and every series field is
    // read-only — editing "this one" cannot silently move the series.
    expect(find.textContaining('09:00'), findsWidgets);
    expect(find.textContaining('This occurrence'), findsWidgets);
    expect(find.byKey(const ValueKey('event-detail-title')), findsOneWidget);
    final title = tester.widget<TextField>(
      find.byKey(const ValueKey('event-detail-title')),
    );
    expect(title.readOnly, isTrue);
    expect(find.text('View series'), findsWidgets);
    // The scope switch itself is a route push owned by the shell; this bare
    // host only proves the control is reachable and the fields are locked.
    expect(
      find.byKey(const ValueKey('event-occurrence-series')),
      findsOneWidget,
    );
    expect(find.byType(RepeatRow), findsOneWidget);
    await _unmount(tester);
  });
}
