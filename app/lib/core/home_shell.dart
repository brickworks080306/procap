import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/friends_map/friends_map_repository.dart';
import '../features/notifications/push_notifications.dart';
import '../l10n/app_localizations.dart';
import '../features/feed/create_sheet.dart';
import 'app_tab.dart';
import 'theme/app_theme.dart';
import 'wide_layout.dart';

/// The frame around every tab: the tab's screen plus the floating bottom menu. Shown once setup is done, so it is
/// also where app-open work starts (sharing the friends map area, turning on push notifications).
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(areaReportProvider);
    ref.watch(pushSetupProvider);
    return Scaffold(
      // Screens scroll under the floating menu.
      extendBody: true,
      body: shell,
      // On wide screens the side menu takes the bottom menu's place.
      bottomNavigationBar: hasSideMenu(context) ? null : ProcapDock(
        currentIndex: shell.currentIndex,
        // Tapping the current tab again returns to its first screen, as in Instagram.
        onTabSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
      ),
    );
  }
}

/// The floating, frosted pill at the bottom: Feed, Explore, Create, Tours, Games. Icons only, as in the design; each
/// still carries its name for screen readers and as a tooltip on long-press.
class ProcapDock extends StatelessWidget {
  const ProcapDock({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tab(AppTab tab) {
      final selected = tab.index == currentIndex;
      return IconButton(
        tooltip: tab.label(l10n),
        isSelected: selected,
        iconSize: 27,
        constraints: const BoxConstraints.tightFor(width: 50, height: 50),
        color: Colors.white.withValues(alpha: 0.55),
        selectedIcon: Icon(tab.selectedIcon, color: Colors.white),
        icon: Icon(tab.icon),
        onPressed: () => onTabSelected(tab.index),
      );
    }

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: Spacing.x4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // No blur behind the dock: blurring the scrolling feed on every frame drops frames on low-cost phones.
          DecoratedBox(
            decoration: BoxDecoration(
              color: procapDock,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Spacing.x2 + 2,
                vertical: Spacing.x1 + 1,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Spacing.x1 + 1,
                children: [
                  tab(AppTab.home),
                  tab(AppTab.explore),
                  _CreateButton(label: l10n.create),
                  tab(AppTab.tours),
                  tab(AppTab.games),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The glossy light-indigo round "+" in the middle of the menu: the app's main action, opening the Create menu.
class _CreateButton extends ConsumerWidget {
  const _CreateButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.x1),
    child: Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: () => showCreateSheet(context, ref),
          radius: 28,
          child: Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: Alignment(0, -1),
                radius: 1.1,
                colors: [Color(0xFFE8F0FF), procapIce, Color(0xFF7AA0EC)],
                stops: [0, 0.52, 1],
              ),
              boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 10, offset: Offset(0, 4), spreadRadius: -4)],
            ),
            child: const Icon(Icons.add, size: 25, color: procapNavy),
          ),
        ),
      ),
    ),
  );
}
