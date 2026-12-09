import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dayspark/core/theme/app_theme.dart';
import 'package:dayspark/domain/providers/default_tab_provider.dart';
import 'package:dayspark/ui/shell/workspace_navigation.dart';
import 'package:dayspark/ui/shell/workspace_top_bar.dart';

/// Below this width the app uses the phone chrome (top bar + bottom tabs).
/// Above it the Direction C shell appears: one 56px bar across the top.
///
/// The threshold is where the desktop frame stops being squeezed: the timeline
/// plus its 356px panel need roughly a thousand pixels before either has to
/// give something up, and a half-screen window reads better with the tab bar.
const double kWorkspaceBreakpoint = 1000;

bool isWorkspaceLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWorkspaceBreakpoint;

/// Desktop chrome for every destination: a single top bar, then the page.
///
/// There is no sidebar. Navigation lives in the bar's day/week/month switch and
/// in the destinations the pages themselves put in front of you, so the
/// timeline keeps the full width it needs.
class WorkspaceScaffold extends ConsumerWidget {
  const WorkspaceScaffold({super.key, required this.child, this.clock});

  final Widget child;

  /// The clock the bar prints. Pages that own a clock hand it down so the bar
  /// and the timeline agree.
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isWorkspaceLayout(context)) return child;
    // The bar prints no shortcut hint, but Ctrl K is the habit the old rail
    // taught; keep it bound so it never silently stops working.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            _openSearch(context),
        // §14.1: Cmd+K on macOS, not only Ctrl+K. Auxiliary surfaces are
        // hosted by this scaffold and otherwise had no shortcut at all.
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            _openSearch(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: context.ds.bg,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WorkspaceTopBar(
                clock: clock,
                onSelect: (tab) => _selectWorkspace(context, ref, tab),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }

  void _openSearch(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    if (router.routerDelegate.currentConfiguration.uri.path == '/search') {
      return;
    }
    router.push('/search');
  }

  /// A destination chosen from an auxiliary page leaves that page and lands
  /// on the workspace. The tab travels in the URL, so the bar and the page
  /// agree even after the covered route is gone.
  void _selectWorkspace(BuildContext context, WidgetRef ref, AppTab tab) {
    ref.read(workspaceTabProvider.notifier).setTab(tab);
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final index = switch (tab) {
      AppTab.action => 0,
      AppTab.calendar => 1,
      AppTab.todos => 2,
    };
    router.go(index == 0 ? '/' : '/?tab=$index');
  }
}
