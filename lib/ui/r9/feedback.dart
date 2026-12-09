import 'package:flutter/material.dart';

/// Replaces obsolete feedback instead of queueing it behind a newer action.
extension R9Feedback on ScaffoldMessengerState {
  /// Shows one bounded, replace-in-place message.
  ///
  /// Flutter 3.47 makes a SnackBar with an action persistent by default
  /// (`persist: snackBar.action != null`). That is why "已完成 · 撤销" and
  /// "已新建 · 查看" used to stay on screen forever, and why a stale Undo in
  /// the previous language could reappear after another message. Every R9
  /// message goes through here, so the product has one lifecycle: a plain
  /// success disappears quickly, an actionable Undo/View gets a bounded window
  /// that matches the business undo window, and the user can always close it.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showR9SnackBar(
    SnackBar snackBar,
  ) {
    clearSnackBars();
    return showSnackBar(
      r9BoundedSnackBar(
        snackBar,
        accessibleNavigation:
            MediaQuery.maybeOf(context)?.accessibleNavigation ?? false,
      ),
    );
  }
}

/// Plain success feedback: long enough to read, short enough not to pile up.
const Duration r9SuccessSnackDuration = Duration(seconds: 2);

/// Actionable feedback (Undo / View): the same five-second window the domain
/// uses for a reversible completion (§8.4).
const Duration r9ActionSnackDuration = Duration(seconds: 5);

/// Material's own default, used only to recognise "the caller did not choose".
const Duration _materialDefaultDuration = Duration(seconds: 4);

/// Normalises a caller-built SnackBar without forcing every call site to
/// remember the framework default.
///
/// - never persists after its window;
/// - actionable messages get [r9ActionSnackDuration] unless the caller chose
///   a specific duration (AI's partial-success detail keeps its longer 7s);
/// - plain messages get [r9SuccessSnackDuration];
/// - actionable messages get a close affordance so they can be dismissed
///   without waiting or tapping the action.
SnackBar r9BoundedSnackBar(
  SnackBar snackBar, {
  bool accessibleNavigation = false,
}) {
  final hasAction = snackBar.action != null;
  final callerChoseDuration = snackBar.duration != _materialDefaultDuration;
  var duration = callerChoseDuration
      ? snackBar.duration
      : hasAction
      ? r9ActionSnackDuration
      : r9SuccessSnackDuration;
  if (accessibleNavigation) {
    // TalkBack/VoiceOver users need time to reach the action. Doubling keeps
    // the message usable without leaving an expired Undo on screen forever.
    duration *= 2;
  }
  return SnackBar(
    key: snackBar.key,
    content: snackBar.content,
    backgroundColor: snackBar.backgroundColor,
    elevation: snackBar.elevation,
    margin: snackBar.margin,
    padding: snackBar.padding,
    width: snackBar.width,
    shape: snackBar.shape,
    hitTestBehavior: snackBar.hitTestBehavior,
    behavior: snackBar.behavior,
    action: snackBar.action,
    actionOverflowThreshold: snackBar.actionOverflowThreshold,
    showCloseIcon: hasAction ? true : snackBar.showCloseIcon,
    closeIconColor: snackBar.closeIconColor,
    duration: duration,
    persist: false,
    animation: snackBar.animation,
    onVisible: snackBar.onVisible,
    dismissDirection: snackBar.dismissDirection,
    clipBehavior: snackBar.clipBehavior,
  );
}
