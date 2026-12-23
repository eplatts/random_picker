import 'package:flutter/material.dart';

/// Runs [action], turning any failure into a snackbar with [failureMessage]
/// so raw exceptions never reach the user.
///
/// Takes the [messenger] rather than a context so callers can grab it up
/// front: the widget that started the action may be gone by the time it
/// fails or an undo is tapped.
///
/// Returns whether [action] completed without throwing.
Future<bool> runGuarded(
  ScaffoldMessengerState messenger,
  Future<void> Function() action, {
  required String failureMessage,
}) async {
  try {
    await action();
    return true;
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(failureMessage)));
    return false;
  }
}
