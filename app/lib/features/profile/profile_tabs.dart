import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../feed/edit_post_sheet.dart';
import '../feed/feed_repository.dart';
import '../feed/photo_feed_controller.dart';
import '../feed/photo_grid.dart';
import '../feed/post_card.dart';
import '../network/team_section.dart';
import '../portfolio/portfolio_section.dart';
import 'profile.dart';
import 'thought_deck.dart';

/// The folder tabs under a profile card, on your own profile and on someone else's, like Instagram's grid tabs:
/// posts with photos, thoughts (text posts), achievements (portfolio) and team. The server decides what a reader may
/// see; only your own profile offers editing. [openTeam] starts on the Team tab.
class ProfileTabs extends ConsumerStatefulWidget {
  const ProfileTabs({super.key, required this.profile, required this.isMine, this.openTeam = false});

  final Profile profile;
  final bool isMine;
  final bool openTeam;

  @override
  ConsumerState<ProfileTabs> createState() => _ProfileTabsState();
}

class _ProfileTabsState extends ConsumerState<ProfileTabs> {
  static const _teamTab = 3;

  /// Posts, Thoughts, Achievements or Team.
  late int _tab = widget.openTeam ? _teamTab : 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final profile = widget.profile;
    Widget boxed(Widget child) => SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
      sliver: SliverToBoxAdapter(child: child),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, 0),
          sliver: SliverToBoxAdapter(
            child: _FolderTabs(
              labels: [l10n.profilePosts, l10n.profileThoughts, l10n.profileAchievements, l10n.profileTeam],
              selected: _tab,
              onSelect: (index) => setState(() => _tab = index),
            ),
          ),
        ),
        DecoratedSliver(
          // The card colour, as the cards; its posts and thoughts scroll inside it.
          decoration: BoxDecoration(
            color: theme.cardTheme.color,
            border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: Spacing.x4)),
              ...switch (_tab) {
                0 => photoGridSlivers(context, ref, (
                  authorId: profile.id,
                  photos: true,
                ), emptyText: widget.isMine ? l10n.profilePostsEmpty : l10n.personPostsEmpty),
                1 => _thoughtSlivers(context, (authorId: profile.id, photos: false)),
                _teamTab => [boxed(TeamSection(profile: profile, isMine: widget.isMine))],
                _ => [boxed(PortfolioSection(userId: profile.id, isMine: widget.isMine))],
              },
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _thoughtSlivers(BuildContext context, PostGrid thoughts) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return switch (ref.watch(photoFeedProvider(thoughts))) {
      AsyncValue(:final value?) when value.items.isEmpty => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x6),
            child: Text(
              widget.isMine ? l10n.profileThoughtsEmpty : l10n.personThoughtsEmpty,
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
      AsyncValue(:final value?) => [
        SliverToBoxAdapter(
          child: ThoughtDeck(
            thoughts: value,
            onLoadMore: ref.read(photoFeedProvider(thoughts).notifier).loadMore,
            onEdit: widget.isMine
                ? (post) async {
                    final saved = await showEditPostSheet(context, post);
                    if (saved != null && context.mounted) ref.read(photoFeedProvider(thoughts).notifier).postEdited(saved);
                  }
                : null,
          ),
        ),
      ],
      AsyncValue(:final error?) => [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x6),
            child: Column(
              children: [
                Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
                TextButton(onPressed: () => ref.invalidate(photoFeedProvider(thoughts)), child: Text(l10n.tryAgain)),
              ],
            ),
          ),
        ),
      ],
      _ => [const SliverToBoxAdapter(child: PostCardSkeleton())],
    };
  }
}

/// The design's folder tabs: the chosen one is card-coloured and joins the panel under it.
class _FolderTabs extends StatelessWidget {
  const _FolderTabs({required this.labels, required this.selected, required this.onSelect});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: Spacing.x1,
      children: [
        for (var index = 0; index < labels.length; index++)
          // Longer names get wider tabs, so "Achievements" fits beside "Team" instead of being cut short.
          Expanded(
            flex: labels[index].characters.length + 4,
            child: Semantics(
              selected: index == selected,
              button: true,
              child: Transform.translate(
                offset: Offset(0, index == selected ? 1 : 0),
                child: Material(
                  // The open folder takes the card colour, joined to the panel under it; the others are clear.
                  color: index == selected ? theme.cardTheme.color : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  child: InkWell(
                    onTap: () => onSelect(index),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.x1),
                      // Shrinks a long name a little to fit, rather than cutting it off.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[index],
                          maxLines: 1,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: index == selected ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
