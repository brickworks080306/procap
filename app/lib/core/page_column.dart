import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'breakpoints.dart';

/// Puts a page in the shared column on tablets and computers: centred, at most [contentMaxWidth] wide, with side
/// padding that grows with the screen. On phones the page is left as it is. Every route gets it (router.dart), so
/// dialogs and bottom sheets still cover the whole window; a page inside another page's column is left alone.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = screenSizeOf(context);
    if (size == ScreenSize.phone || context.dependOnInheritedWidgetOfExactType<_InColumn>() != null) return child;
    final media = MediaQuery.of(context);
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: LayoutBuilder(
        builder: (context, area) {
          final width = math.min(area.maxWidth - 2 * size.pagePadding, contentMaxWidth);
          return Center(
            child: SizedBox(
              width: width,
              // Screens that size things by the window (photos, chat bubbles) size them by the column.
              child: MediaQuery(
                data: media.copyWith(size: Size(width, media.size.height)),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InColumn extends InheritedWidget {
  const _InColumn({required super.child});

  @override
  bool updateShouldNotify(_InColumn oldWidget) => false;
}
