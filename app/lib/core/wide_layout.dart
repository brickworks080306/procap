import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/feed/create_sheet.dart';
import '../features/onboarding/setup_status.dart';
import '../l10n/app_localizations.dart';
import 'app_tab.dart';
import 'router.dart';

/// From this width (tablets, laptops, desktops) the app shows a side menu instead of the bottom menu.
const wideScreenWidth = 600.0;

/// Screens never get wider than this, so posts, chats and forms keep the shape they have on a phone, as on
/// Instagram and Facebook in a browser.
const contentMaxWidth = 680.0;

/// One app for every screen: on phones it is left as it is; on wide screens every screen sits in a centred
/// column, with a side menu (icon and word) once the person is signed in and set up.
class ResponsiveFrame extends ConsumerWidget {
  const ResponsiveFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    if (media.size.width < wideScreenWidth) return child;
    final showMenu = ref.watch(setupStatusProvider).value == SetupStatus.complete;
    final menu = showMenu ? _SideMenu(router: ref.watch(routerProvider), extended: media.size.width >= 1200) : null;
    return Row(
      children: [
        ?menu,
        Expanded(
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: LayoutBuilder(builder: (context, area) {
              final width = math.min(area.maxWidth, contentMaxWidth);
              return Center(
                child: SizedBox(
                  width: width,
                  // Screens that size things by the window (photos, chat bubbles) size them by the column.
                  child: MediaQuery(
                    data: media.copyWith(size: Size(width, media.size.height)),
                    child: _MenuBeside(shown: showMenu, child: child),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

/// Whether the side menu is on screen, so the bottom menu stays hidden.
bool hasSideMenu(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_MenuBeside>()?.shown ?? false;

class _MenuBeside extends InheritedWidget {
  const _MenuBeside({required this.shown, required super.child});

  final bool shown;

  @override
  bool updateShouldNotify(_MenuBeside oldWidget) => shown != oldWidget.shown;
}

/// The places of the bottom menu plus Chat and Profile, which on a phone open from the top bar.
enum _Place {
  feed('/home', Icons.notes),
  explore('/explore', Icons.explore_outlined),
  tours('/tours', Icons.smart_display_outlined),
  games('/play', Icons.sports_esports_outlined),
  chat('/chat', Icons.chat_bubble_outline),
  profile('/profile', Icons.person_outline);

  const _Place(this.path, this.icon);

  final String path;
  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    _Place.feed => AppTab.home.label(l10n),
    _Place.explore => AppTab.explore.label(l10n),
    _Place.tours => AppTab.tours.label(l10n),
    _Place.games => AppTab.games.label(l10n),
    _Place.chat => l10n.tabChat,
    _Place.profile => l10n.tabProfile,
  };

  bool isAt(String location) => location == path || location.startsWith('$path/') || (this == chat && location.startsWith('/chats/'));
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
        return NavigationRail(
          extended: extended,
          labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
          selectedIndex: selected < 0 ? null : selected,
          onDestinationSelected: (index) => router.go(_Place.values[index].path),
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
              NavigationRailDestination(icon: Icon(place.icon), label: Text(place.label(l10n))),
          ],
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
        IconButton.filled(onPressed: onPressed, icon: Icon(Icons.add, semanticLabel: label), iconSize: 28),
        ExcludeSemantics(child: Text(label, style: Theme.of(context).textTheme.labelMedium)),
      ],
    );
  }
}
