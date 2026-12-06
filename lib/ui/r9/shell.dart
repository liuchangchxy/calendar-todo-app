import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/providers/account_provider.dart';
import '../../domain/providers/feature_flags_provider.dart';
import '../../domain/providers/sync_client_provider.dart';
import '../../domain/providers/theme_provider.dart';
import '../../l10n/r9_locale.dart';
import '../../l10n/r9_strings.dart';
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

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      ref.read(r9ClockProvider.notifier).state = DateTime.now();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyInitial());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _applyInitial() {
    if (_applied || !mounted) return;
    _applied = true;
    final query = widget.initialQuery;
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
    } else if (tab == null &&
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
            current.composer != null) {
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

    final open = query['open'];
    if (open == 'todo') {
      final id = int.tryParse(query['id'] ?? '');
      if (id != null) {
        workspace.openTodo(id, occurrence: query['occurrence']);
      }
    } else if (open == 'event') {
      final id = int.tryParse(query['id'] ?? '');
      if (id != null) {
        final occurrence = int.tryParse(query['occurrenceStart'] ?? '');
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
      if (overlay != null) workspace.openOverlay(overlay);
    }

    final composer = query['composer'];
    if (composer != null) {
      workspace.openComposer(
        R9ComposerRequest(isEvent: composer == 'event', date: date),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    R9Locale.code = Localizations.localeOf(context).languageCode;
    final workspace = ref.watch(r9WorkspaceProvider);
    final desktop = context.r9Desktop;
    final width = MediaQuery.sizeOf(context).width;
    final ds = context.r9;

    final workspaceView = switch (workspace.overlay) {
      R9Overlay.settings => R9SettingsPage(
        initialSection: _settingsSection(workspace.settingsSection),
      ),
      R9Overlay.account => const R9AccountPage(),
      R9Overlay.search => const R9SearchPage(),
      R9Overlay.ai => const R9AiPage(),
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
                    workspace.composer == null)
                  _dock(context, ref, workspace.view),
              ],
            ),
            if (workspace.composer != null)
              Positioned.fill(
                child: R9ComposerOverlay(
                  request: workspace.composer!,
                  onClose: () =>
                      ref.read(r9WorkspaceProvider.notifier).closeComposer(),
                ),
              ),
          ],
        ),
      ),
    );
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
    final sync = ref.watch(syncStatusProvider);
    final loggedIn = account?.email != null;
    final synced = loggedIn && sync.lastSyncAt != null;
    final activeWorkspace =
        workspace.overlay == R9Overlay.none && !workspace.hasDetail;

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
          Tooltip(
            message: loggedIn
                ? (synced ? r9s.synced : r9s.syncing)
                : r9s.localOnly,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: loggedIn ? (synced ? ds.success : ds.primary) : ds.faint,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _AvatarButton(
            initial: loggedIn
                ? (account!.email!.substring(0, 1).toUpperCase())
                : '?',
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
            (R9View.todo, r9s.todo, Icons.checklist),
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
    final meta =
        HardwareKeyboard.instance.isMetaPressed ||
        HardwareKeyboard.instance.isControlPressed;
    final typing =
        FocusManager.instance.primaryFocus?.context?.widget is EditableText;

    if (meta && event.logicalKey == LogicalKeyboardKey.keyK) {
      if (workspace.composer != null) return KeyEventResult.handled;
      if (workspace.overlay == R9Overlay.search) {
        notifier.closeOverlay();
      } else {
        notifier.openOverlay(R9Overlay.search);
      }
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      if (workspace.composer != null) {
        notifier.closeComposer();
      } else if (workspace.overlay != R9Overlay.none) {
        notifier.closeOverlay();
      } else if (workspace.hasDetail) {
        notifier.closeDetail();
      }
      return KeyEventResult.handled;
    }
    if (typing ||
        workspace.composer != null ||
        workspace.overlay != R9Overlay.none) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyN) {
      notifier.openComposer(R9ComposerRequest(date: workspace.browseDate));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyE) {
      notifier.openComposer(
        R9ComposerRequest(isEvent: true, date: workspace.browseDate),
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

  final String initial;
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
        child: Text(
          initial,
          style: R9Type.micro.copyWith(fontSize: 11, color: ds.muted),
        ),
      ),
    );
  }
}
