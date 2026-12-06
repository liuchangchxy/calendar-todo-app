import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:dayspark/infrastructure/platform/home_widget_interactivity.dart';
import 'package:dayspark/ui/r9/shell.dart';

Page<void> _page(Widget child) => NoTransitionPage(child: child);

/// Translate a legacy location (the old router's paths, or a widget deep link)
/// into the rebuilt shell's query language.
///
/// The shell owns navigation in-app; paths only survive for widget and external
/// deep links and for saved links. Mapping them here keeps `dayspark://…`
/// working without a second navigation stack.
String? _legacyRedirect(Uri uri) {
  final schemeLocation = widgetDeepLinkLocation(uri);
  if (schemeLocation != null && schemeLocation != uri.toString()) {
    return schemeLocation;
  }
  final path = uri.path;
  final query = uri.queryParameters;
  String withQuery(String location, Map<String, String> extra) {
    final merged = {...query, ...extra};
    return Uri(path: location, queryParameters: merged).toString();
  }

  if (path == '/quick-add') return null;
  if (path == '/todo/detail' || path == '/todo/edit') {
    final id = query['id'];
    return withQuery('/', {
      'tab': '2',
      'open': 'todo',
      if (id != null) 'id': id,
      if (query['occurrence'] != null) 'occurrence': query['occurrence']!,
    });
  }
  if (path == '/event/detail' || path == '/event/edit') {
    final id = query['id'];
    return withQuery('/', {
      'tab': '1',
      'open': 'event',
      if (id != null) 'id': id,
      if (query['occurrenceStart'] != null)
        'occurrenceStart': query['occurrenceStart']!,
    });
  }
  if (path == '/todo/new') {
    return withQuery('/', {
      'composer': 'todo',
      if (query['due'] != null) 'due': query['due']!,
      if (query['dueHasTime'] != null) 'dueHasTime': query['dueHasTime']!,
      if (query['start'] != null) 'start': query['start']!,
      if (query['end'] != null) 'end': query['end']!,
      if (query['summary'] != null) 'summary': query['summary']!,
      if (query['calendarId'] != null) 'calendarId': query['calendarId']!,
      if (query['date'] != null) 'date': query['date']!,
    });
  }
  if (path == '/event/new') {
    return withQuery('/', {
      'composer': 'event',
      if (query['start'] != null) 'start': query['start']!,
      if (query['end'] != null) 'end': query['end']!,
      if (query['allDay'] != null) 'allDay': query['allDay']!,
      if (query['summary'] != null) 'summary': query['summary']!,
      if (query['location'] != null) 'location': query['location']!,
      if (query['calendarId'] != null) 'calendarId': query['calendarId']!,
      if (query['date'] != null) 'date': query['date']!,
    });
  }
  if (path == '/settings') {
    return withQuery('/', {
      'open': 'settings',
      if (query['section'] != null) 'section': query['section']!,
    });
  }
  if (path == '/account') {
    return withQuery('/', {'open': 'account'});
  }
  if (path == '/search') {
    return withQuery('/', {
      'open': 'search',
      if (query['q'] != null) 'q': query['q']!,
    });
  }
  if (path == '/ai-chat') {
    return withQuery('/', {'open': 'ai', 'aimode': 'chat'});
  }
  if (path == '/me') {
    return withQuery('/', {'tab': 'me'});
  }
  if (path == '/tags') {
    return withQuery('/', {'open': 'settings', 'section': 'tags'});
  }
  if (path == '/trash') {
    return withQuery('/', {'open': 'settings', 'section': 'trash'});
  }
  if (path == '/calendars') {
    return withQuery('/', {'open': 'settings', 'section': 'calendar'});
  }
  if (path == '/about' || path == '/feedback') {
    return withQuery('/', {'open': 'settings', 'section': 'about'});
  }
  return null;
}

String _initialLocationFromPlatform() {
  final raw = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  return widgetDeepLinkLocation(Uri.tryParse(raw)) ?? '/';
}

/// The legacy-path mapping, exposed so route-contract tests can assert it
/// without booting the singleton router.
@visibleForTesting
String? legacyRedirectForTest(Uri uri) => _legacyRedirect(uri);

abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: _initialLocationFromPlatform(),
    redirect: (context, state) => _legacyRedirect(state.uri),
    errorBuilder: (context, state) {
      if (!kReleaseMode) {
        debugPrint(
          '[GoRouter] ERROR at ${state.matchedLocation}: ${state.error}',
        );
      }
      return R9AppShell(initialQuery: const {'tab': 'today'});
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        pageBuilder: (context, state) =>
            _page(R9AppShell(initialQuery: state.uri.queryParameters)),
      ),
      GoRoute(
        path: '/quick-add',
        name: 'quickAdd',
        pageBuilder: (context, state) {
          final date = state.uri.queryParameters['date'];
          final isEvent = state.uri.queryParameters['type'] == 'event';
          return _page(
            R9AppShell(
              initialQuery: {
                'composer': isEvent ? 'event' : 'todo',
                if (date != null) 'date': date,
              },
            ),
          );
        },
      ),
    ],
  );
}
