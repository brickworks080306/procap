import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_tab.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../feed/photo_feed_controller.dart';
import '../feed/create_sheet.dart';
import '../levels/level_strip.dart';
import '../levels/levels_repository.dart';
import '../network/network_providers.dart';
import '../network/team_controls.dart';
import '../sharing/share_card.dart';
import '../sharing/share_card_screen.dart';
import '../stories/stories_row.dart';
import 'profile.dart';
import 'profile_providers.dart';
import 'profile_tabs.dart';
import 'profile_view.dart';

/// Your own profile, opened from the top bar, as the design: the credential card with your counts, Edit profile and
/// Settings, then folder tabs for your posts with photos, your thoughts (text posts), your achievements (portfolio)
/// and your team. Share and Saved sit in the bar; the round photo on the card adds to your story. [openTeam] opens
/// the Team tab, from a team invite notification.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.openTeam = false});

  final bool openTeam;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    final shareCode = profile.value?.shareCode;
    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          label: l10n.tabProfile,
          excludeSemantics: true,
          // Shrinks rather than cutting to "PR…" when the actions leave little room on a narrow phone.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              l10n.appName.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Audiowide',
                fontSize: 28,
                letterSpacing: 0.9,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
        // Opened from the top bar, so Back returns there; after a jump straight here, Back goes to the Feed.
        leading: context.canPop() ? null : BackButton(onPressed: () => context.go(AppTab.home.path)),
        actions: [
          // The profile covers the tab bar and its + button, so it carries its own, as Instagram's profile does.
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => showCreateSheet(context, ref, composerPath: '/profile/new-post'),
            icon: const Icon(Icons.add_box_outlined),
            label: Text(l10n.create),
          ),
          // The sharing loop starts here: a card for WhatsApp Status with the person's invite link.
          if (profile.value case final me? when shareCode != null)
            IconButton(
              tooltip: l10n.shareMyProfile,
              icon: const Icon(Icons.ios_share_outlined),
              onPressed: () => showShareCard(
                context,
                ShareCard.profile(name: me.fullName, photoPath: me.photoPath, shareCode: shareCode),
              ),
            ),
          IconButton(
            tooltip: l10n.saved,
            icon: const Icon(Icons.bookmark_border),
            onPressed: () => context.push('/profile/saved'),
          ),
        ],
      ),
      body: switch (profile) {
        AsyncData(value: final me?) => _body(context, me),
        AsyncError(:final error) => ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
            TextButton(onPressed: () => ref.invalidate(myProfileProvider), child: Text(l10n.tryAgain)),
          ],
        ),
        AsyncData() => Center(child: Text(l10n.profileNotFound)),
        _ => ListView(padding: const EdgeInsets.all(Spacing.x4), children: const [ProfileViewSkeleton()]),
      },
    );
  }

  Widget _body(BuildContext context, Profile me) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photos = (authorId: me.id, photos: true);
    final thoughts = (authorId: me.id, photos: false);
    final outlined = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      foregroundColor: theme.colorScheme.onSurface,
      side: BorderSide(color: theme.colorScheme.onSurface, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: theme.textTheme.labelLarge,
    );
    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(photoFeedProvider(photos));
        ref.invalidate(photoFeedProvider(thoughts));
        ref.invalidate(myProfileFiguresProvider);
        ref.invalidate(myLevelProvider);
        ref.invalidate(followCountsProvider(me.id));
        refreshTeams(ref);
        return ref.refresh(myProfileProvider.future);
      },
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, 0),
            sliver: SliverList.list(
              children: [
                ProfileView(
                  profile: me,
                  level: ref.watch(myLevelProvider).value?.level,
                  follows: ref.watch(followCountsProvider(me.id)).value,
                  figures: ref.watch(myProfileFiguresProvider).value,
                  ring: (label: l10n.profileAddStory, onTap: () => addToStory(context, ref)),
                ),
                const SizedBox(height: Spacing.x3),
                const LevelStrip(),
                const SizedBox(height: Spacing.x3),
                Row(
                  spacing: Spacing.x2,
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: outlined,
                        onPressed: () => context.push('/profile/edit'),
                        child: Text(l10n.editProfile),
                      ),
                    ),
                    OutlinedButton.icon(
                      style: outlined.copyWith(minimumSize: const WidgetStatePropertyAll(Size(0, 48))),
                      onPressed: () => context.push('/profile/settings'),
                      icon: const Icon(Icons.settings_outlined, size: 21),
                      label: Text(l10n.settingsHeading),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.x2),
                Row(
                  spacing: Spacing.x2,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: outlined,
                        onPressed: () => context.push('/profile/insights'),
                        icon: const Icon(Icons.insights_outlined, size: 21),
                        label: Text(l10n.insights),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: outlined,
                        onPressed: () => context.push('/profile/courses'),
                        icon: const Icon(Icons.school_outlined, size: 21),
                        label: Text(l10n.coursesTitle),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ProfileTabs(profile: me, isMine: true, openTeam: widget.openTeam),
        ],
      ),
    );
  }
}
