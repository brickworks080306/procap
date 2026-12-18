import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/feed/create_sheet.dart';
import '../features/onboarding/setup_status.dart';
import '../l10n/app_localizations.dart';
import 'app_tab.dart';
import 'breakpoints.dart';
import 'router.dart';

/// The one frame around every page of the app (set in main.dart). Phones get the page as designed, with the bottom
/// menu. Tablets and computers get a side menu with the same places, and the page in a centred column of at most
/// [contentMaxWidth], with side padding that grows with the screen.
class PageFrame extends ConsumerWidget {
  const PageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final size = ScreenSize.forWidth(media.size.width);
    if (size == ScreenSize.phone) return WindowSize(size: size, hasSideMenu: false, child: child);

    final showMenu = ref.watch(setupStatusProvider).value == SetupStatus.complete;
    return Row(
      children: [
        if (showMenu) _SideMenu(router: ref.watch(routerProvider), extended: size == ScreenSize.computer),
        Expanded(
          child: ColoredBox(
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
                      child: WindowSize(size: size, hasSideMenu: showMenu, child: child),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The same places as the phone's bottom menu; Chat and Profile stay in the top bar on every screen, as on a phone.
enum _Place {
  feed(AppTab.home),
  explore(AppTab.explore),
  tours(AppTab.tours),
  games(AppTab.games);

  const _Place(this.tab);

  final AppTab tab;

  bool isAt(String location) => location == tab.path || location.startsWith('${tab.path}/');
}

class _SideMenu extends ConsumerWidget {
  const _SideMenu({required this.router, required this.extended});

  final GoRouter router;
  final bool extended;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) {
        final location = router.routerDelegate.currentConfiguration.uri.path;
        final selected = _Place.values.indexWhere((place) => place.isAt(location));
        // Scrolls on short screens (a phone on its side); clear of notches on the left.
        return SafeArea(
          right: false,
          child: NavigationRail(
            scrollable: true,
            extended: extended,
            labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
            selectedIndex: selected < 0 ? null : selected,
            onDestinationSelected: (index) => router.go(_Place.values[index].tab.path),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: _CreateButton(
                extended: extended,
                label: l10n.create,
                // The menu sits beside the app's navigator, so the Create menu opens through it.
                onPressed: () {
                  final navigatorContext = router.routerDelegate.navigatorKey.currentContext;
                  if (navigatorContext != null) showCreateSheet(navigatorContext, ref);
                },
              ),
            ),
            destinations: [
              for (final place in _Place.values)
                NavigationRailDestination(
                  icon: Icon(place.tab.icon),
                  selectedIcon: Icon(place.tab.selectedIcon),
                  label: Text(place.tab.label(l10n)),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The app's main action, as the round + is on a phone.
class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.extended, required this.label, required this.onPressed});

  final bool extended;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (extended) {
      // The theme makes buttons fill their row; in the menu it is as wide as the menu's labels.
      return SizedBox(
        width: 200,
        child: FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.add), label: Text(label)),
      );
    }
    return Column(
      children: [
        IconButton.filled(
          onPressed: onPressed,
          icon: Icon(Icons.add, semanticLabel: label),
          iconSize: 28,
        ),
        ExcludeSemantics(child: Text(label, style: Theme.of(context).textTheme.labelMedium)),
      ],
    );
  }
}
