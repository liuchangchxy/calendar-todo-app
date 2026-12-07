import 'package:flutter/material.dart';

/// Replace obsolete feedback instead of queueing it behind a newer action.
extension R9Feedback on ScaffoldMessengerState {
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showR9SnackBar(
    SnackBar snackBar,
  ) {
    clearSnackBars();
    removeCurrentSnackBar();
    return showSnackBar(snackBar);
  }
}
