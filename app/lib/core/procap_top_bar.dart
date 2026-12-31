import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/chats_controller.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/profile_photo.dart';
import '../features/profile/profile_providers.dart';
import '../l10n/app_localizations.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode.dart';
import 'widgets/line_icon.dart';
import 'widgets/procap_wordmark.dart';
import 'live_signals.dart';

/// The bar on top of every tab: the PROCAP wordmark, then day/night, search (exploring your city), messages,
/// notifications and your photo (which opens your profile).
class ProcapTopBar extends ConsumerWidget implements PreferredSizeWidget {
  const ProcapTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNight = theme.brightness == Brightness.dark;
    ref.watch(liveSignalsProvider);
    final unreadChats = ref.watch(unreadChatsProvider).value ?? 0;
    final photoPath = ref.watch(myProfileProvider).value?.photoPath;
    final me = ref.watch(myProfileProvider).value;
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 56,
      titleSpacing: Spacing.x6 - 2,
      // Shrinks rather than clips on a small phone, where the wordmark and five icons share the bar.
      title: ExcludeSemantics(
        child: const ProcapWordmark(),
      ),
      actions: [
        IconButton(
          tooltip: isNight ? l10n.dayMode : l10n.nightMode,
          icon: LineIcon(isNight ? LineIcons.sun : LineIcons.moon),
          onPressed: () => ref.read(themeModeProvider.notifier).select(isNight ? ThemeMode.light : ThemeMode.dark),
        ),
        IconButton(
          tooltip: l10n.search,
          icon: const LineIcon(LineIcons.search),
          onPressed: () => context.push('/profile/search'),
        ),
        IconButton(
          tooltip: l10n.messages,
          icon: Badge(
            isLabelVisible: unreadChats > 0,
            backgroundColor: procapIce,
            textColor: procapNavy,
            textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700),
            label: Text(unreadChats >= 99 ? '99+' : '$unreadChats'),
            child: const Icon(Icons.send_outlined),
          ),
          onPressed: () async {
            await context.push('/chat');
            ref.invalidate(unreadChatsProvider);
          },
        ),
        const NotificationsBell(),
        IconButton(
          tooltip: l10n.tabProfile,
          icon: PersonSquare(name: me?.fullName ?? '', photoPath: photoPath, size: 36, round: true),
          onPressed: () => context.push('/profile'),
        ),
        const SizedBox(width: Spacing.x3),
      ],
    );
  }
}
