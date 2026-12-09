import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/r9_settings_strings.dart';
import '../../feedback.dart';
import '../../tokens.dart';
import 'settings_common.dart';

/// The provider container that outlives the widget which started an action.
///
/// An Undo runs after its sheet has closed, so the sheet's `ref` is already
/// disposed; the container is not.
ProviderContainer r9CapturedContainer(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false);

/// A themed toast with an Undo action (the prototype's `DS.toast(msg, '撤销',
/// fn)`).
///
/// [undo] returns null when the undo really took effect, or a sentence saying
/// why it refused. The refusal is shown verbatim — an undo that would delete
/// newer work must say so instead of quietly claiming success (U46/U89).
///
/// Callers that show the toast *after* closing a sheet must capture
/// [r9UndoToastOn] first: the sheet's own context is gone by then, and so is
/// its `ref`.
void r9UndoToast(
  BuildContext context,
  String message, {
  required Future<String?> Function() undo,
  String? success,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  r9UndoToastOn(
    messenger,
    context.r9,
    context.r9s,
    message,
    undo: undo,
    success: success,
  );
}

/// The context-free form: everything it needs was captured before the sheet
/// that started the action closed.
void r9UndoToastOn(
  ScaffoldMessengerState messenger,
  DsColors ds,
  R9SettingsStrings s,
  String message, {
  required Future<String?> Function() undo,
  String? success,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showR9SnackBar(
      SnackBar(
        backgroundColor: ds.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        content: Text(
          message,
          style: R9Type.body.copyWith(color: ds.bg, fontSize: 12.5),
        ),
        action: SnackBarAction(
          label: s.undoAction,
          textColor: ds.bg,
          onPressed: () async {
            final refusal = await undo();
            messenger
              ..hideCurrentSnackBar()
              ..showR9SnackBar(
                SnackBar(
                  backgroundColor: ds.ink,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 3),
                  content: Text(
                    refusal ?? success ?? s.undoDone,
                    style: R9Type.body.copyWith(color: ds.bg, fontSize: 12.5),
                  ),
                ),
              );
          },
        ),
      ),
    );
}
