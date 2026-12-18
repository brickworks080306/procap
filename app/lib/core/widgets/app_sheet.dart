import 'package:flutter/material.dart';

import '../breakpoints.dart';

/// Opens a panel over the page the way each device expects: a bottom sheet on a phone, a centred dialog on a tablet
/// or computer, where a sheet across the bottom of a big screen is far from the pointer. Closes with
/// Navigator.pop either way, so the panel's content needs no changes.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool showDragHandle = true,
  bool isScrollControlled = false,
}) {
  if (screenSizeOf(context) == ScreenSize.phone) {
    return showModalBottomSheet<T>(
      context: context,
      showDragHandle: showDragHandle,
      isScrollControlled: isScrollControlled,
      builder: builder,
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 520, maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        // The room a bottom sheet's drag handle would leave above the content.
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}
