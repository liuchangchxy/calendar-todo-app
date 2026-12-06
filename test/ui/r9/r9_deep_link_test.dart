import 'package:dayspark/core/router/app_router.dart';
import 'package:dayspark/ui/r9/pages/ai_page.dart';
import 'package:dayspark/ui/r9/pages/calendar_page.dart';
import 'package:dayspark/ui/r9/pages/todo_page.dart';
import 'package:dayspark/ui/r9/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/r9_harness.dart';

/// Deep links are a public contract: widgets, saved links and external apps
/// still send the old paths. Each one must land on the same capability in the
/// rebuilt shell — not merely open a tab that happens to be nearby.
void main() {
  group('legacy paths map to the rebuilt surfaces', () {
    Map<String, String> redirect(String path) {
      final location = legacyRedirectForTest(Uri.parse(path));
      expect(location, isNotNull, reason: '$path should redirect');
      return Uri.parse(location!).queryParameters;
    }

    test('detail and edit links open the same live record', () {
      expect(redirect('/todo/detail?id=7&occurrence=occ-7'), {
        'tab': '2',
        'open': 'todo',
        'id': '7',
        'occurrence': 'occ-7',
      });
      expect(redirect('/todo/edit?id=7'), {
        'tab': '2',
        'open': 'todo',
        'id': '7',
      });
      expect(redirect('/event/edit?id=9&occurrenceStart=2026-01-02T09:00:00'), {
        'tab': '1',
        'open': 'event',
        'id': '9',
        'occurrenceStart': '2026-01-02T09:00:00',
      });
    });

    test('settings keeps its section', () {
      expect(redirect('/settings?section=tags'), {
        'open': 'settings',
        'section': 'tags',
      });
    });

    test('tags, trash and calendars open their settings section', () {
      expect(redirect('/tags'), {'open': 'settings', 'section': 'tags'});
      expect(redirect('/trash'), {'open': 'settings', 'section': 'trash'});
      expect(redirect('/calendars'), {
        'open': 'settings',
        'section': 'calendar',
      });
      expect(redirect('/about'), {'open': 'settings', 'section': 'about'});
      expect(redirect('/feedback'), {'open': 'settings', 'section': 'about'});
    });

    test('search keeps q and ai-chat opens the conversation', () {
      expect(redirect('/search?q=paper'), {'open': 'search', 'q': 'paper'});
      expect(redirect('/ai-chat'), {'open': 'ai', 'aimode': 'chat'});
    });

    test('creation links keep the fields they carried', () {
      final event = legacyRedirectForTest(
        Uri.parse(
          '/event/new?start=1767225600000&end=1767229200000&allDay=false'
          '&summary=Design+review&location=Room+3&calendarId=2&date=2026-01-02',
        ),
      )!;
      final eventUri = Uri.parse(event);
      expect(eventUri.queryParameters['composer'], 'event');
      expect(eventUri.queryParameters['start'], '1767225600000');
      expect(eventUri.queryParameters['end'], '1767229200000');
      expect(eventUri.queryParameters['summary'], 'Design review');
      expect(eventUri.queryParameters['location'], 'Room 3');
      expect(eventUri.queryParameters['calendarId'], '2');
      expect(eventUri.queryParameters['date'], '2026-01-02');

      final todo = legacyRedirectForTest(
        Uri.parse('/todo/new?due=2026-01-02&dueHasTime=false&summary=Buy+milk'),
      )!;
      final todoUri = Uri.parse(todo);
      expect(todoUri.queryParameters['composer'], 'todo');
      expect(todoUri.queryParameters['due'], '2026-01-02');
      expect(todoUri.queryParameters['dueHasTime'], 'false');
      expect(todoUri.queryParameters['summary'], 'Buy milk');
    });

    test('widget links keep their existing behaviour', () {
      expect(redirect('dayspark://open/todos?view=inbox'), {
        'tab': '2',
        'view': 'inbox',
      });
      expect(redirect('dayspark://open/calendar?date=2026-01-02'), {
        'tab': '1',
        'date': '2026-01-02',
      });
      // `/quick-add` is a real route, so the redirect stays out of its way.
      expect(legacyRedirectForTest(Uri.parse('/quick-add?type=event')), isNull);
    });
  });

  group('the shell applies a deep link', () {
    r9TestWidgets('settings section link opens that section', (tester) async {
      await pumpR9App(
        tester,
        desktop: true,
        initialQuery: const {'open': 'settings', 'section': 'tags'},
      );
      expect(find.byType(R9SettingsPage), findsOneWidget);
      expect(find.text('全部标签'), findsOneWidget);
    });

    r9TestWidgets('ai-chat link lands on the conversation', (tester) async {
      await pumpR9App(
        tester,
        desktop: true,
        preferences: const {'feature_aiAssistant': true},
        initialQuery: const {'open': 'ai', 'aimode': 'chat'},
      );
      expect(find.byType(R9AiPage), findsOneWidget);
      expect(find.textContaining('还没有模型配置'), findsOneWidget);
    });

    r9TestWidgets('a creation link seeds the composer', (tester) async {
      final start = DateTime(2026, 1, 2, 10);
      final end = start.add(const Duration(hours: 1));
      await pumpR9App(
        tester,
        desktop: true,
        initialQuery: {
          'composer': 'event',
          'summary': '设计评审',
          'location': '三楼会议室',
          'start': '${start.millisecondsSinceEpoch}',
          'end': '${end.millisecondsSinceEpoch}',
        },
      );
      expect(find.text('设计评审'), findsWidgets);
      expect(find.text('三楼会议室'), findsWidgets);
    });

    r9TestWidgets('a search link lands with its query painted', (tester) async {
      await pumpR9App(
        tester,
        desktop: true,
        initialQuery: const {'open': 'search', 'q': '论文'},
      );
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, '论文');
    });

    r9TestWidgets('the tab and view links still select the right page', (
      tester,
    ) async {
      await pumpR9App(
        tester,
        desktop: true,
        initialQuery: const {'tab': '2', 'view': 'all'},
      );
      expect(find.byType(TodoPage), findsOneWidget);
      expect(find.byType(CalendarPage), findsNothing);
    });
  });
}
