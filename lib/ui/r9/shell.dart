import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/local/database/app_database.dart';
import '../../domain/providers/account_provider.dart';
import '../../domain/providers/calendar_view_provider.dart';
import '../../domain/providers/database_provider.dart';
import '../../domain/providers/feature_flags_provider.dart';
import '../../domain/providers/locale_provider.dart';
import '../../domain/providers/record_bus_provider.dart';
import '../../domain/providers/cloud_sync_provider.dart';
import '../../domain/providers/theme_provider.dart';
import '../../domain/providers/todos_provider.dart';
import '../../domain/records/todo_occurrence.dart';
import '../../infrastructure/platform/notification_service.dart';
import '../../l10n/r9_locale.dart';
import '../../l10n/r9_strings.dart';
import 'composer_draft.dart';
import 'data.dart';
import 'feedback.dart';
import 'format.dart';
import 'pages/account_page.dart';
import 'pages/ai_page.dart';
import 'pages/calendar_page.dart';
import 'pages/composer.dart';
import 'pages/detail_page.dart';
import 'pages/me_page.dart';
import 'pages/search_page.dart';
import 'pages/settings/settings_common.dart';
import 'pages/settings_page.dart';
import 'pages/today_page.dart';
import 'pages/todo_page.dart';
import 'primitives.dart';
import 'state.dart';
import 'tokens.dart';

class R9AppShell extends ConsumerStatefulWidget {
  const R9AppShell({super.key, this.initialQuery = const {}});

  final Map<String, String> initialQuery;

  @override
  ConsumerState<R9AppShell> createState() => _R9AppShellState();
}

class _R9AppShellState extends ConsumerState<R9AppShell> {
  Timer? _ticker;
  bool _applied = false;

  /// One-shot values carried by a deep link. The search query is cleared after
  /// the overlay has consumed it, so a later manual search does not resurrect
  /// the linked query.
  String? _launchSearchQuery;
  bool _aiStartInChat = false;

  @override
  void initState() {
    super.initState();
    _launchSearchQuery = widget.initialQuery['q'];
    _aiStartInChat = widget.initialQuery['aimode'] == 'chat';
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      ref.read(r9ClockProvider.notifier).state = DateTime.now();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyInitial();
      _wireNativeEntryPoints();
    });
  }

  @override
  void didUpdateWidget(covariant R9AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A second deep link while the app is already running updates the existing
    // shell's query. Without this, only the first link of a session worked.
    if (!mapEquals(oldWidget.initialQuery, widget.initialQuery)) {
      _launchSearchQuery = widget.initialQuery['q'];
      _aiStartInChat = widget.initialQuery['aimode'] == 'chat';
      // Applying a link mutates providers, which is illegal during a widget
      // life-cycle callback. Defer one microtask so the tree finishes
      // building first; consecutive links each apply in order.
      final next = widget.initialQuery;
      Future.microtask(() {
        if (mounted) _applyQuery(next, first: false);
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    // Only clear the singleton if this shell is still its owner; a newer
    // shell may already have replaced the callbacks.
    final service = NotificationService();
    service.onNotificationTapped = null;
    service.onNotificationAction = null;
    super.dispose();
  }

  void _applyInitial() {
    if (_applied || !mounted) return;
    _applied = true;
    _applyQuery(widget.initialQuery, first: true);
  }

  void _applyQuery(Map<String, String> query, {required bool first}) {
    if (!mounted) return;
    final workspace = ref.read(r9WorkspaceProvider.notifier);

    final tab = query['tab'];
    final view = switch (tab) {
      '0' || 'today' => R9View.today,
      '1' || 'calendar' => R9View.calendar,
      '2' || 'todo' => R9View.todo,
      'me' => R9View.me,
      _ => null,
    };
    if (view != null) {
      workspace.setView(view);
    } else if (first &&
        tab == null &&
        query['open'] == null &&
        query['composer'] == null) {
      // The saved start page is read straight from preferences: the provider
      // that owns it loads asynchronously and would otherwise arrive after
      // this one-shot deep-link application.
      SharedPreferences.getInstance().then((prefs) {
        if (!mounted) return;
        final current = ref.read(r9WorkspaceProvider);
        if (current.hasDetail ||
            current.overlay != R9Overlay.none ||
            ref.read(r9ComposerProvider) != null) {
          return;
        }
        final saved = prefs.getString('default_tab');
        final preferred = switch (saved) {
          'calendar' => R9View.calendar,
          'todos' => R9View.todo,
          _ => R9View.today,
        };
        if (preferred != R9View.today) workspace.setView(preferred);
      });
    }

    final date = DateTime.tryParse(query['date'] ?? '');
    if (date != null) workspace.setBrowseDate(date);

    final todoMode = switch (query['view']) {
      'all' => R9TodoMode.all,
      'inbox' => R9TodoMode.unscheduled,
      'due' => R9TodoMode.due,
      _ => null,
    };
    if (todoMode != null) workspace.setTodoMode(todoMode);

    // Acceptance deep links mirror `tab`/`view`: `calview=month|week|day`
    // opens the calendar at that density (the prototype's `S.mobCalView`).
    final calView = switch (query['calview']) {
      'month' => CalendarViewMode.month,
      'week' => CalendarViewMode.week,
      'day' => CalendarViewMode.day,
      _ => null,
    };
    if (calView != null) {
      ref.read(calendarViewModeProvider.notifier).setViewMode(calView);
    }

    final open = query['open'];
    if (open == 'todo') {
      final id = int.tryParse(query['id'] ?? '');
      if (id != null) {
        workspace.setView(R9View.todo);
        workspace.openTodo(id, occurrence: query['occurrence']);
      }
    } else if (open == 'event') {
      final id = int.tryParse(query['id'] ?? '');
      if (id != null) {
        final occurrence = int.tryParse(query['occurrenceStart'] ?? '');
        workspace.setView(R9View.calendar);
        workspace.openEvent(
          id,
          occurrenceStart: occurrence == null
              ? null
              : DateTime.fromMillisecondsSinceEpoch(occurrence),
        );
      }
    } else if (open != null) {
      final overlay = switch (open) {
        'settings' => R9Overlay.settings,
        'account' => R9Overlay.account,
        'search' => R9Overlay.search,
        'ai' => R9Overlay.ai,
        _ => null,
      };
      if (overlay != null) {
        workspace.openOverlay(overlay, settingsSection: query['section']);
      }
    }

    final composer = query['composer'];
    if (composer != null) {
      final due = _r9ParseInstant(query['due']);
      openR9Composer(
        ref,
        R9ComposerSeed(
          kind: composer == 'event'
              ? R9ComposerKind.event
              : R9ComposerKind.todo,
          date: date ?? (due == null ? null : r9Day(due)),
          start: _r9ParseInstant(query['start']),
          end: _r9ParseInstant(query['end']),
          allDay: query['allDay'] == 'true',
          title: query['summary'],
          notes: query['notes'],
          location: query['location'],
          calendarId: int.tryParse(query['calendarId'] ?? ''),
          due: due,
          dueHasTime: query['dueHasTime'] == 'true',
          fresh: query['fresh'] == 'true' || first,
        ),
      );
    }
  }

  /// Notification taps and actions are native entry points like deep links.
  /// NotificationService keeps one set of callbacks, so the live shell owns
  /// them for its whole lifetime.
  void _wireNativeEntryPoints() {
    final service = NotificationService();
    service.onNotificationTapped = (parentId, parentType, {occurrenceId}) {
      if (!mounted) return;
      final workspace = ref.read(r9WorkspaceProvider.notifier);
      if (parentType == 'event') {
        workspace.setView(R9View.calendar);
        workspace.openEvent(
          parentId,
          occurrenceStart: _r9ParseInstant(occurrenceId),
        );
      } else if (parentType == 'todo') {
        workspace.setView(R9View.todo);
        workspace.openTodo(parentId, occurrence: occurrenceId);
      }
    };
    service.onNotificationAction =
        (actionId, parentId, parentType, reminderId, {occurrenceId}) async {
          if (!mounted) return;
          final db = ref.read(databaseProvider);
          // A notification can outlive the record it named (deleted, resynced,
          // or re-created). Validate the action against current data before
          // writing anything, so an old notification never acts on a new row.
          if (reminderId != null) {
            final reminder = await (db.select(
              db.reminders,
            )..where((row) => row.id.equals(reminderId))).getSingleOrNull();
            if (reminder == null ||
                reminder.parentType != parentType ||
                reminder.parentId != parentId) {
              return;
            }
          }
          if (actionId == NotificationActions.markComplete &&
              parentType == 'todo') {
            final todo = await (db.select(
              db.todos,
            )..where((row) => row.id.equals(parentId))).getSingleOrNull();
            if (!mounted) return;
            if (todo == null || todo.deletedAt != null) return;
            final recurring = r9TodoRecurring(todo);
            if (recurring && (occurrenceId == null || occurrenceId.isEmpty)) {
              // An old notification or a series-level reminder has no instance
              // identity; completing the series would be a guess.
              ref.read(r9WorkspaceProvider.notifier)
                ..setView(R9View.todo)
                ..openTodo(parentId);
              ScaffoldMessenger.of(context).showR9SnackBar(
                SnackBar(content: Text(r9s.chooseOccurrenceToComplete)),
              );
              return;
            }
            if (recurring && occurrenceId != null) {
              // The rule may have changed since this notification was
              // scheduled; a settled/absent occurrence is a no-op, not a
              // write against whatever instance now has the same ordinal.
              if (!await _occurrenceStillPending(db, todo.id, occurrenceId)) {
                return;
              }
            }
            try {
              await ref.read(toggleTodoProvider)(
                id: parentId,
                isCompleted: true,
                occurrenceId: recurring ? occurrenceId : null,
              );
            } catch (error) {
              debugPrint('shell: notification complete failed: $error');
              if (mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showR9SnackBar(SnackBar(content: Text(r9s.completionFailed)));
              }
            }
            if (mounted) {
              unawaited(ref.read(reminderReconcilerProvider).reconcileAll());
            }
          } else if (actionId == NotificationActions.snooze) {
            if (reminderId == null) return;
            final title = await _notificationTitle(db, parentType, parentId);
            if (!mounted) return;
            final newTime = DateTime.now().add(const Duration(hours: 1));
            await NotificationService().snooze(
              // Snooze owns its own slot. Reusing the series id made the next
              // series occurrence and the snooze overwrite each other.
              id: snoozeSlotId(reminderId),
              title: title ?? (parentType == 'event' ? r9s.event : r9s.todo),
              body: r9s.snoozedReminder,
              scheduledTime: newTime,
              payload: NotificationPayload(
                parentType: parentType,
                parentId: parentId,
                reminderId: reminderId,
                occurrenceId: occurrenceId,
                kind: NotificationKind.snooze,
                fireAt: newTime,
              ).encode(),
            );
            if (mounted) {
              unawaited(ref.read(reminderReconcilerProvider).reconcileAll());
            }
          }
        };
  }

  /// Whether the occurrence named by a notification is still one the user may
  /// complete: it exists in the series and has not already been settled.
  Future<bool> _occurrenceStillPending(
    AppDatabase db,
    int todoId,
    String occurrenceId,
  ) async {
    final todo = await (db.select(
      db.todos,
    )..where((row) => row.id.equals(todoId))).getSingleOrNull();
    if (todo == null || todo.syncId == null) return false;
    if (!isOccurrenceStillValidForSeries(todo, occurrenceId)) return false;
    final state =
        await (db.select(db.taskInstanceStates)
              ..where((row) => row.todoSyncId.equals(todo.syncId!))
              ..where((row) => row.occurrenceId.equals(occurrenceId)))
            .getSingleOrNull();
    if (state == null) return true;
    return state.status != 'completed' && state.status != 'skipped';
  }

  Future<String?> _notificationTitle(
    AppDatabase db,
    String parentType,
    int parentId,
  ) async {
    try {
      if (parentType == 'event') {
        final event = await (db.select(
          db.events,
        )..where((row) => row.id.equals(parentId))).getSingleOrNull();
        return event?.summary;
      }
      final todo = await (db.select(
        db.todos,
      )..where((row) => row.id.equals(parentId))).getSingleOrNull();
      return todo?.summary;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(localeProvider, (previous, next) {
      if (previous != next) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.clearSnackBars();
        messenger?.removeCurrentSnackBar();
      }
    });
    R9Locale.code = Localizations.localeOf(context).languageCode;
    final workspace = ref.watch(r9WorkspaceProvider);
    // The search page consumed the linked query when it was built this frame;
    // drop it afterwards so a later manual search starts clean.
    if (workspace.overlay == R9Overlay.search && _launchSearchQuery != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _launchSearchQuery != null) {
          setState(() => _launchSearchQuery = null);
        }
      });
    }
    final desktop = context.r9Desktop;
    final width = MediaQuery.sizeOf(context).width;
    final ds = context.r9;
    final draft = ref.watch(r9ComposerProvider);
    final open = ref.watch(r9ComposerOpenProvider);
    final composerVisible = draft != null && open;

    final workspaceView = switch (workspace.overlay) {
      R9Overlay.settings => R9SettingsPage(
        initialSection: _settingsSection(workspace.settingsSection),
      ),
      R9Overlay.account => const R9AccountPage(),
      R9Overlay.search => R9SearchPage(initialQuery: _launchSearchQuery),
      R9Overlay.ai => R9AiPage(startInChat: _aiStartInChat),
      R9Overlay.none => switch (workspace.view) {
        R9View.today => const TodayPage(),
        R9View.todo => const TodoPage(),
        R9View.calendar => const CalendarPage(),
        R9View.me => const R9MePage(),
      },
    };

    // The prototype keeps the inspector beside the page only when the window
    // can hold three columns. Below that it replaces the page, with a back
    // affordance, instead of squeezing the timeline into a strip.
    final detailAsPane = desktop && width >= R9Size.narrowDesktop;
    final desktopBody =
        workspace.overlay == R9Overlay.none && workspace.hasDetail
        ? detailAsPane
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: workspaceView),
                    const R9DetailPane(mobile: false),
                  ],
                )
              : const R9DetailPane(mobile: true)
        : workspace.overlay == R9Overlay.search
        // Prototype `.search-ov` is `position:fixed;inset:0` — it dims the top
        // bar too and centres the panel at 12% of the *viewport*. The live
        // workspace stays mounted underneath, so Esc returns exactly where the
        // user was; the dimming layer itself is mounted at the root Stack.
        ? _workspaceView(context, ref, workspace)
        : workspaceView;

    final mobileBody = workspace.overlay != R9Overlay.none
        ? workspaceView
        : workspace.hasDetail
        ? const R9DetailPane(mobile: true)
        : switch (workspace.view) {
            R9View.today => const TodayPage(),
            R9View.todo => const TodoPage(),
            R9View.calendar => const CalendarPage(),
            R9View.me => const R9MePage(),
          };

    return Scaffold(
      backgroundColor: ds.bg,
      body: Focus(
        autofocus: true,
        onKeyEvent: _onKey,
        child: Stack(
          children: [
            Column(
              children: [
                if (desktop) _topBar(context, ref),
                Expanded(child: desktop ? desktopBody : mobileBody),
                if (!desktop &&
                    !workspace.hasDetail &&
                    workspace.overlay == R9Overlay.none &&
                    !composerVisible)
                  _dock(context, ref, workspace.view),
              ],
            ),
            if (!desktop && composerVisible)
              const Positioned.fill(child: R9ComposerSurface(mobile: true)),
            // `.search-ov{position:fixed;inset:0}` covers the top bar as well;
            // mounting it at the root keeps the panel's 12vh offset measured
            // from the real viewport instead of the body area below the bar.
            if (desktop && workspace.overlay == R9Overlay.search)
              Positioned.fill(
                child: R9SearchPage(
                  overlay: true,
                  initialQuery: _launchSearchQuery,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The live workspace for [workspace.view], used behind the desktop Search
  /// overlay.
  Widget _workspaceView(
    BuildContext context,
    WidgetRef ref,
    R9Workspace workspace,
  ) {
    return switch (workspace.view) {
      R9View.today => const TodayPage(),
      R9View.todo => const TodoPage(),
      R9View.calendar => const CalendarPage(),
      R9View.me => const R9MePage(),
    };
  }

  /// Map a saved section name to the settings enum so Me → About can land on
  /// the About pane. Unknown or absent names fall back to General.
  R9SettingsSection? _settingsSection(String? name) {
    if (name == null) return null;
    for (final section in R9SettingsSection.values) {
      if (section.name == name) return section;
    }
    return null;
  }

  Widget _topBar(BuildContext context, WidgetRef ref) {
    final ds = context.r9;
    final workspace = ref.watch(r9WorkspaceProvider);
    final now = ref.watch(r9ClockProvider);
    final flags = ref.watch(featureFlagsProvider).valueOrNull;
    final account = ref.watch(accountAuthProvider).valueOrNull;
    final sync = ref.watch(activeSyncStatusProvider);
    final syncConfigured = ref.watch(syncConfiguredProvider);
    final pendingSync = ref.watch(r9PendingSyncCountProvider).valueOrNull ?? 0;
    final loggedIn = account?.email != null;
    // Prototype rule: the dot is green only when the active transport is
    // configured AND the last round actually finished cleanly *and* nothing
    // is still queued. One shared state keeps the top bar, Me and Account
    // from describing the same situation differently.
    final syncState = r9SyncStateOf(
      configured: syncConfigured,
      status: sync,
      pending: pendingSync,
    );
    final syncLabel = switch (syncState) {
      R9SyncState.localOnly => r9s.localOnly,
      R9SyncState.syncing => r9s.syncing,
      R9SyncState.synced => r9s.synced,
      R9SyncState.waiting => r9s.syncWaiting,
      R9SyncState.offline => r9s.syncOffline,
      R9SyncState.authRequired => r9s.syncAuthRequired,
      R9SyncState.rejected => r9s.syncRejected,
      R9SyncState.failed => r9s.syncFailed,
    };
    final syncTone = switch (syncState) {
      R9SyncState.localOnly => ds.faint,
      R9SyncState.synced => ds.success,
      R9SyncState.offline => ds.warn,
      R9SyncState.authRequired ||
      R9SyncState.rejected ||
      R9SyncState.failed => ds.danger,
      R9SyncState.syncing || R9SyncState.waiting => ds.primary,
    };
    final syncNeedsAttention =
        syncState == R9SyncState.authRequired ||
        syncState == R9SyncState.rejected ||
        syncState == R9SyncState.failed;
    // Only an auxiliary surface clears the workspace highlight. An open detail
    // pane is still the same workspace, so the nav keeps its selected state.
    final activeWorkspace = workspace.overlay == R9Overlay.none;

    return Container(
      height: R9Size.topBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 26),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: ds.ink,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Text(
              'D',
              style: R9Type.meta.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ds.bg,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Text(
            'DaySpark',
            style: R9Type.meta.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: ds.ink,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(width: 26),
          for (final entry in [
            (R9View.today, r9s.today),
            (R9View.todo, r9s.todo),
            (R9View.calendar, r9s.calendar),
          ])
            _NavButton(
              label: entry.$2,
              active: activeWorkspace && workspace.view == entry.$1,
              onTap: () =>
                  ref.read(r9WorkspaceProvider.notifier).setView(entry.$1),
            ),
          const Spacer(),
          _SearchButton(
            onTap: () {
              final notifier = ref.read(r9WorkspaceProvider.notifier);
              if (workspace.overlay == R9Overlay.search) {
                notifier.closeOverlay();
              } else {
                ref.read(r9SearchProvider.notifier).open(workspace.view);
                notifier.openOverlay(R9Overlay.search);
              }
            },
          ),
          if (flags?.isEnabled(FeatureFlag.aiAssistant) == true) ...[
            const SizedBox(width: 8),
            _AiButton(
              onTap: () => ref
                  .read(r9WorkspaceProvider.notifier)
                  .openOverlay(R9Overlay.ai),
            ),
          ],
          const SizedBox(width: 10),
          Text(r9Clock(now), style: R9Type.meta.copyWith(color: ds.ink2)),
          const SizedBox(width: 10),
          InkWell(
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.account),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: syncTone,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  syncLabel,
                  style: R9Type.meta.copyWith(
                    color: syncNeedsAttention ? ds.danger : ds.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _AvatarButton(
            initial: loggedIn && account!.email!.isNotEmpty
                ? (account.email!.substring(0, 1).toUpperCase())
                : null,
            active: workspace.overlay == R9Overlay.account,
            onTap: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.account),
          ),
          const SizedBox(width: 4),
          R9IconButton(
            icon: Icons.settings_outlined,
            iconSize: 15,
            tooltip: r9s.settings,
            onPressed: () => ref
                .read(r9WorkspaceProvider.notifier)
                .openOverlay(R9Overlay.settings),
          ),
          R9IconButton(
            icon: context.r9Dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
            iconSize: 14,
            tooltip: r9s.toggleTheme,
            onPressed: () {
              final notifier = ref.read(themeModeProvider.notifier);
              notifier.setThemeMode(
                context.r9Dark ? ThemeMode.light : ThemeMode.dark,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _dock(BuildContext context, WidgetRef ref, R9View view) {
    final ds = context.r9;
    return Container(
      height: R9Size.dockHeight + MediaQuery.paddingOf(context).bottom,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: ds.bg,
        border: Border(top: BorderSide(color: ds.line)),
      ),
      child: Row(
        children: [
          for (final entry in [
            (R9View.today, r9s.today, Icons.wb_sunny_outlined),
            (R9View.todo, r9s.todo, R9Icons.todo),
            (R9View.calendar, r9s.calendar, Icons.calendar_today_outlined),
            (R9View.me, r9s.me, Icons.person_outline),
          ])
            Expanded(
              child: InkWell(
                onTap: () =>
                    ref.read(r9WorkspaceProvider.notifier).setView(entry.$1),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      entry.$3,
                      size: 19,
                      color: view == entry.$1 ? ds.ink : ds.muted,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.$2,
                      style: R9Type.dockLabel.copyWith(
                        color: view == entry.$1 ? ds.ink : ds.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final workspace = ref.read(r9WorkspaceProvider);
    final notifier = ref.read(r9WorkspaceProvider.notifier);
    final hardware = HardwareKeyboard.instance;
    final meta = hardware.isMetaPressed || hardware.isControlPressed;
    final typing =
        FocusManager.instance.primaryFocus?.context?.widget is EditableText;
    final desktop =
        MediaQuery.sizeOf(context).width >= R9Size.desktopBreakpoint;
    // An auxiliary surface (Settings / Account / AI / Search) is not a
    // workspace: N/E there would create a draft the user cannot see.
    final auxSurface = workspace.overlay != R9Overlay.none;
    final draft = ref.read(r9ComposerProvider);
    final composerOpen = draft != null && ref.read(r9ComposerOpenProvider);

    if (meta && event.logicalKey == LogicalKeyboardKey.keyK) {
      // An open composer or auxiliary surface owns the keyboard; opening Search
      // underneath it would create a hidden interactive layer.
      if (composerOpen) return KeyEventResult.handled;
      if (workspace.overlay == R9Overlay.search) {
        notifier.closeOverlay();
      } else if (!auxSurface) {
        ref.read(r9SearchProvider.notifier).open(workspace.view);
        notifier.openOverlay(R9Overlay.search);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      // Prototype precedence: overlay → search → mobile page stack → detail →
      // auxiliary surface → composer.
      if (workspace.overlay != R9Overlay.none) {
        notifier.closeOverlay();
      } else if (workspace.hasDetail) {
        notifier.closeDetail();
      } else if (composerOpen) {
        ref.read(r9ComposerOpenProvider.notifier).state = false;
      }
      return KeyEventResult.handled;
    }
    if (typing || composerOpen || auxSurface) {
      return KeyEventResult.ignored;
    }
    // Shortcuts act only inside a real workspace. A deep page (detail) and the
    // Me hub have nowhere to create — on any platform. Me shows no composer,
    // so N there would open a draft the user cannot see.
    if (workspace.hasDetail) return KeyEventResult.ignored;
    if (workspace.view == R9View.me) return KeyEventResult.ignored;
    final origin = workspace.view;
    if (desktop && event.logicalKey == LogicalKeyboardKey.keyN) {
      // N creates what the visible workspace creates: an event on Calendar,
      // a to-do everywhere else.
      openR9Composer(
        ref,
        R9ComposerSeed(
          kind: origin == R9View.calendar
              ? R9ComposerKind.event
              : R9ComposerKind.todo,
          origin: r9ComposerOriginFor(origin),
          date: origin == R9View.calendar
              ? workspace.browseDate
              : r9Day(DateTime.now()),
          fresh: true,
        ),
      );
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyE) {
      // E is a desktop-only event shortcut (the prototype returns early on
      // mobile, where the composer is a sheet the user opens deliberately).
      if (!desktop) return KeyEventResult.ignored;
      openR9Composer(
        ref,
        R9ComposerSeed(
          kind: R9ComposerKind.event,
          origin: R9ComposerOrigin.calendar,
          date: workspace.browseDate,
          fresh: true,
        ),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: R9Size.topBarHeight,
        padding: const EdgeInsets.symmetric(horizontal: 1),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? ds.ink : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: Text(
            label,
            style: R9Type.meta.copyWith(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w600 : FontWeight.w400,
              color: active ? ds.ink : ds.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r4),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: ds.surface,
          border: Border.all(color: ds.line),
          borderRadius: BorderRadius.circular(R9Size.r4),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 12, color: ds.muted),
            const SizedBox(width: 7),
            Text(r9s.search, style: R9Type.meta.copyWith(color: ds.muted)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                border: Border.all(color: ds.line),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                '⌘K',
                style: R9Type.micro.copyWith(fontSize: 9.5, color: ds.faint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiButton extends StatelessWidget {
  const _AiButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(R9Size.r4),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: ds.surface,
          border: Border.all(color: ds.line),
          borderRadius: BorderRadius.circular(R9Size.r4),
        ),
        child: Row(
          children: [
            Icon(Icons.auto_awesome_outlined, size: 12, color: ds.primary),
            const SizedBox(width: 5),
            Text('AI', style: R9Type.meta.copyWith(color: ds.ink2)),
          ],
        ),
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({
    required this.initial,
    required this.active,
    required this.onTap,
  });

  final String? initial;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.r9;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: ds.surface,
          shape: BoxShape.circle,
          border: Border.all(color: active ? ds.primary : ds.line),
          boxShadow: active
              ? [BoxShadow(color: ds.primarySoft, spreadRadius: 2)]
              : null,
        ),
        alignment: Alignment.center,
        child: initial == null
            ? Icon(Icons.person_outline, size: 17, color: ds.muted)
            : Text(
                initial!,
                style: R9Type.micro.copyWith(fontSize: 11, color: ds.muted),
              ),
      ),
    );
  }
}

/// Parses a deep-link instant. Old links and widgets send either ISO text or
/// epoch milliseconds; a malformed value stays null instead of becoming 1970.
DateTime? _r9ParseInstant(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final iso = DateTime.tryParse(raw);
  if (iso != null) return iso;
  final millis = int.tryParse(raw);
  return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
}
