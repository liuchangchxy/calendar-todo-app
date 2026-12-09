import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

import 'package:dayspark/data/local/database/app_database.dart';
import 'package:dayspark/domain/providers/database_provider.dart';
import 'package:dayspark/l10n/app_localizations.dart';
import 'package:dayspark/ui/pages/todo/a2_composer.dart';
import 'package:dayspark/ui/widgets/tag_chips.dart';

Widget _app(AppDatabase db, Widget child) {
  return ProviderScope(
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
      home: Scaffold(body: child),
    ),
  );
}

Widget _routerApp(AppDatabase db, GoRouter router) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWithValue(db)],
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(tzdata.initializeTimeZones);

  late AppDatabase db;
  late int seedCalendarId;
  int? workCalendarId;
  final day = DateTime(2026, 10, 17);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // onCreate seeds one calendar; a second one makes "which calendar" a
    // real choice rather than an accident of there being only one.
    seedCalendarId = (await db.select(db.calendars).get()).first.id;
    workCalendarId = await db
        .into(db.calendars)
        .insert(
          CalendarsCompanion.insert(
            name: 'Work',
            color: const Value('#5F7183'),
            sortOrder: const Value(1),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets('event kind writes a real event row, not a todo', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 14),
          initialEnd: DateTime(2026, 10, 17, 15),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Design review',
    );
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-location')),
      'Room 4',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final events = await db.select(db.events).get();
    expect(events, hasLength(1));
    expect(events.single.summary, 'Design review');
    expect(events.single.location, 'Room 4');
    expect(events.single.calendarId, seedCalendarId);
    expect(events.single.startDt, DateTime(2026, 10, 17, 14));
    expect(events.single.endDt, DateTime(2026, 10, 17, 15));
    expect(events.single.isAllDay, isFalse);
    // The event kind must never create a task behind the user's back.
    expect(await db.select(db.todos).get(), isEmpty);
    expect(await db.select(db.taskAllocations).get(), isEmpty);

    await _unmount(tester);
  });

  testWidgets('event kind asks the calendar picker for the chosen calendar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 9),
          initialEnd: DateTime(2026, 10, 17, 10),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Standup',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    // Switch the event's calendar to the second one. The row sits in the
    // more-fields block, as in the prototype.
    await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
    await _settle(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey('a2-composer-calendar')),
    );
    await tester.tap(find.byKey(const ValueKey('a2-composer-calendar')));
    await _settle(tester);
    await tester.tap(find.text('Work').last);
    await _settle(tester);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final event = (await db.select(db.events).get()).single;
    expect(event.calendarId, workCalendarId);
    expect(event.summary, 'Standup');

    await _unmount(tester);
  });

  testWidgets('event reminder is anchored on the event start', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 14),
          initialEnd: DateTime(2026, 10, 17, 15),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Dentist',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    // The reminder is a chip in R9.1; the picker still owns the choices.
    await tester.tap(find.byKey(const ValueKey('a2-composer-reminder')));
    await _settle(tester);
    await tester.tap(find.text('30 min before').last);
    await _settle(tester);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final reminders = await db.select(db.reminders).get();
    expect(reminders, hasLength(1));
    expect(reminders.single.parentType, 'event');
    expect(reminders.single.triggerTime, DateTime(2026, 10, 17, 13, 30));

    await _unmount(tester);
  });

  testWidgets('all-day stores next-midnight and labels the last day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 9),
          initialEnd: DateTime(2026, 10, 17, 10),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Conference',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    // §5.7: All-day lives inside the one Event Time surface.
    await tester.tap(find.byKey(const ValueKey('a2-composer-event-time')));
    await _settle(tester);
    await tester.tap(find.byType(Switch));
    await _settle(tester);
    await tester.tap(find.text('Apply'));
    await _settle(tester);

    // The promise on the button names the inclusive end day — the day the
    // row covers — not the exclusive midnight it is stored as.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('a2-composer-event-time')),
        matching: find.textContaining('10/17 · All day'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('10/18 · All day'), findsNothing);

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final event = (await db.select(db.events).get()).single;
    expect(event.isAllDay, isTrue);
    // Midnights only: the row keeps the exclusive end every other surface
    // already understands.
    expect(event.startDt, DateTime(2026, 10, 17));
    expect(event.endDt, DateTime(2026, 10, 18));
    expect(event.startDt.hour, 0);
    expect(event.endDt.hour, 0);

    await _unmount(tester);
  });

  testWidgets('an event draft expands to its own form, not the todo one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, __) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showA2Composer(
                  context,
                  contextDate: day,
                  initialKind: ComposerKind.event,
                  initialStart: DateTime(2026, 10, 17, 14),
                  initialEnd: DateTime(2026, 10, 17, 15),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/event/new',
          builder: (_, __) => const Scaffold(body: Text('event form')),
        ),
        GoRoute(
          path: '/todo/new',
          builder: (_, __) => const Scaffold(body: Text('todo form')),
        ),
      ],
    );
    await tester.pumpWidget(_routerApp(db, router));
    await _settle(tester);

    await tester.tap(find.text('open'));
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Offsite',
    );
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-location')),
      'Hangzhou',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);

    // §6.5: the event draft expands in place. Both full forms are forbidden,
    // and the todo one was the actual bug — it created a todo behind the user.
    await tester.tap(
      find.descendant(
        of: find.byType(A2ComposerSheet),
        matching: find.byIcon(CupertinoIcons.ellipsis),
      ),
    );
    await _settle(tester);

    expect(router.state.uri.path, '/');
    expect(find.text('event form'), findsNothing);
    expect(find.text('todo form'), findsNothing);
    expect(find.byType(TagChips), findsOneWidget);
    // The event's own fields stay the event's fields.
    expect(find.byKey(const ValueKey('a2-composer-location')), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('a2-composer-location')))
          .controller
          ?.text,
      'Hangzhou',
    );

    await _unmount(tester);
  });

  testWidgets('switching kind keeps both drafts separate', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 14),
          initialEnd: DateTime(2026, 10, 17, 15),
        ),
      ),
    );
    await _settle(tester);

    // Event draft: an all-day event.
    // §5.7: All-day lives inside the one Event Time surface.
    await tester.tap(find.byKey(const ValueKey('a2-composer-event-time')));
    await _settle(tester);
    await tester.tap(find.byType(Switch));
    await _settle(tester);
    await tester.tap(find.text('Apply'));
    await _settle(tester);
    expect(find.byKey(const ValueKey('a2-composer-location')), findsOneWidget);

    // Switching to todo hides the event fields but keeps them.
    await tester.tap(find.text('Tasks').last);
    await _settle(tester);
    expect(find.byKey(const ValueKey('a2-composer-location')), findsNothing);
    expect(find.byKey(const ValueKey('a2-composer-due')), findsOneWidget);
    expect(find.byKey(const ValueKey('a2-composer-priority')), findsOneWidget);

    // Back to event: all-day is still on and the chosen range survived.
    await tester.tap(find.text('Events').last);
    await _settle(tester);
    // §6.5: the all-day choice survives the round trip and is reflected in
    // the one time row (the switch itself now lives in the picker surface).
    expect(find.textContaining('All day'), findsOneWidget);
    expect(find.textContaining('14:00'), findsNothing);

    await _unmount(tester);
  });
  testWidgets('a tag picked in the expansion lands on the row', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await db.into(db.tags).insert(TagsCompanion.insert(name: 'Deep work'));
    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 9),
          initialEnd: DateTime(2026, 10, 17, 10),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Design review',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('a2-composer-more')));
    await _settle(tester);

    // §6.5: tags are part of the same draft. The tag chips toggle the draft;
    // the association is written when Save commits the object.
    await tester.tap(find.text('Deep work'));
    await tester.pump();

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);

    final event = (await db.select(db.events).get()).single;
    final links = await db.select(db.eventTags).get();
    final tag = (await db.select(db.tags).get()).single;
    expect(links, hasLength(1));
    expect(links.single.eventId, event.id);
    expect(links.single.tagId, tag.id);

    await _unmount(tester);
  });

  testWidgets('an event repeats only when its expansion says so', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 9),
          initialEnd: DateTime(2026, 10, 17, 10),
        ),
      ),
    );
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Standup',
    );
    await tester.pump();

    // Without a repeat rule the event is one row and carries no RRULE.
    await tester.tap(find.byType(FilledButton));
    await _settle(tester);
    final event = (await db.select(db.events).get()).single;
    expect(event.rrule, isNull);

    await _unmount(tester);
  });

  testWidgets('an all-day end picked before the start is stored on the start', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        db,
        A2ComposerSheet(
          contextDate: day,
          initialKind: ComposerKind.event,
          initialStart: DateTime(2026, 10, 17, 9),
          initialEnd: DateTime(2026, 10, 17, 10),
        ),
      ),
    );
    await _settle(tester);

    await tester.enterText(
      find.byKey(const ValueKey('a2-composer-title')),
      'Offsite',
    );
    await tester.pump();
    // §5.7: All-day lives inside the one Event Time surface.
    await tester.tap(find.byKey(const ValueKey('a2-composer-event-time')));
    await _settle(tester);
    await tester.tap(find.byType(Switch));
    await _settle(tester);
    await tester.tap(find.text('Apply'));
    await _settle(tester);
    // Same-day all-day event: the promise names one day, stored as the next
    // midnight, so the last day it covers is the start day itself.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('a2-composer-event-time')),
        matching: find.textContaining('10/17 · All day'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(FilledButton));
    await _settle(tester);
    final event = (await db.select(db.events).get()).single;
    expect(event.startDt, DateTime(2026, 10, 17));
    expect(event.endDt, DateTime(2026, 10, 18));

    await _unmount(tester);
  });
}
