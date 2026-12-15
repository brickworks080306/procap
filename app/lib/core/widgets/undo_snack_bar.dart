import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../friendly_error_message.dart';

/// A bar saying what was just done, with Undo for a few seconds. A snackbar with an action stays until dismissed by
/// default; this one must go away by itself, because some callers act only once it closes (a declined request is
/// sent then).
SnackBar undoSnackBar(BuildContext context, String message, VoidCallback onUndo) => SnackBar(
      content: Text(message),
      action: SnackBarAction(label: AppLocalizations.of(context).undo, onPressed: onUndo),
      persist: false,
    );

/// Mistakes are safe: [onHide] takes something off the screen at once, and [send] makes the change only once the
/// Undo bar closes without Undo. [onRestore] puts it back on Undo, or when [send] fails (the error is shown); it may
/// run after the screen is gone, so it checks `mounted`.
void sendAfterUndo(
  BuildContext context,
  String message, {
  required VoidCallback onHide,
  required VoidCallback onRestore,
  required Future<void> Function() send,
}) {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  onHide();
  messenger.showSnackBar(undoSnackBar(context, message, onRestore)).closed.then((reason) async {
    if (reason == SnackBarClosedReason.action) return;
    try {
      await send();
    } catch (error) {
      onRestore();
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  });
}
