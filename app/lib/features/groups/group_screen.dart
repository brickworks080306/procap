import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'community_group.dart';
import 'groups_providers.dart';
import 'community_cover.dart';
import 'community_join_button.dart';
import 'thread_tile.dart';
import '../../core/widgets/load_more_footer.dart';

/// One community, as in the design: a cover banner, a card with its name, members, description, Join and Start a
/// discussion, its sub-groups, then its discussions, most upvoted first. Members start discussions; admins can remove
/// them.
class GroupScreen extends ConsumerWidget {
  const GroupScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final group = ref.watch(communityGroupProvider(groupId));
    final role = ref.watch(myGroupRoleProvider(groupId));
    final isMember = role.value == GroupRole.member || role.value == GroupRole.admin;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.all(Spacing.x1),
          // Dark behind the arrow so it shows on any cover.
          child: BackButton(style: IconButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white)),
        ),
      ),
      body: switch (group) {
        AsyncValue(:final value?) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(communityGroupProvider(groupId));
              ref.invalidate(subGroupsProvider(groupId));
              await ref.refresh(groupThreadsProvider(groupId).future).then((_) {}, onError: (_) {});
            },
            child: _body(context, ref, value, role.value, isMember),
          ),
        AsyncValue(:final error?) => Center(child: Text(friendlyErrorMessage(error, l10n))),
        _ => const SafeArea(child: SkeletonList()),
      },
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, CommunityGroup group, GroupRole? role, bool isMember) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = ProcapColors.of(context);
    final threads = ref.watch(groupThreadsProvider(groupId));
    final subGroups = ref.watch(subGroupsProvider(groupId)).value ?? const [];
    Widget note(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
          child: Material(
            color: colors.tile,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card + 1)),
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x6 - 2),
              child: Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onTileMuted)),
            ),
          ),
        );
    return ListView(
      padding: const EdgeInsets.only(bottom: Spacing.x8 * 3),
      children: [
        // The card overlaps the bottom of the banner and sets the header's height, however long the description.
        Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 172,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CommunityCover(groupId: group.id, photoUrl: group.coverUrl, radius: 0),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0x73000000)], stops: [0.4, 1]),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.x4, 120, Spacing.x4, Spacing.x2),
              child: _HeadCard(group: group, role: role, isMember: isMember),
            ),
          ],
        ),
        if (subGroups.isNotEmpty || isMember && group.parentId == null)
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
              children: [
                for (final sub in subGroups)
                  Padding(
                    padding: const EdgeInsets.only(right: Spacing.x2),
                    child: Center(
                      child: ActionChip(
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        label: Text(sub.name),
                        onPressed: () => context.push('/profile/groups/${sub.id}'),
                      ),
                    ),
                  ),
                if (isMember && group.parentId == null)
                  Center(
                    child: ActionChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      avatar: const Icon(Icons.add),
                      label: Text(l10n.addSubGroup),
                      onPressed: () => context.push('/profile/groups/new?parent=$groupId'),
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x6 - 2, Spacing.x4, Spacing.x6 - 2, Spacing.x3),
          child: Row(
            children: [
              Expanded(child: Semantics(header: true, child: Text(l10n.discussions, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)))),
              const SizedBox(width: Spacing.x2),
              Flexible(
                child: Text(
                  l10n.discussionsOrder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: procapMono, fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
        if (!isMember)
          note(l10n.joinToReadCommunity)
        else
          ...switch (threads) {
            AsyncValue(:final value?) when value.items.isEmpty => [note(l10n.noDiscussionsYet)],
            AsyncValue(:final value?) => [
                for (final thread in value.items) ThreadTile(thread: thread, isAdmin: role == GroupRole.admin),
                LoadMoreFooter(
                  hasMore: value.hasMore,
                  error: value.loadMoreError,
                  onLoadMore: ref.read(groupThreadsProvider(groupId).notifier).loadMore,
                ),
              ],
            AsyncValue(:final error?) => [Padding(padding: const EdgeInsets.all(Spacing.x4), child: Text(friendlyErrorMessage(error, l10n)))],
            _ => [const SkeletonList()],
          },
      ],
    );
  }
}

/// The card over the banner: name, members, description, Join and Start a discussion.
class _HeadCard extends StatelessWidget {
  const _HeadCard({required this.group, required this.role, required this.isMember});

  final CommunityGroup group;
  final GroupRole? role;
  final bool isMember;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = ProcapColors.of(context);
    return Material(
      color: colors.tile,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card + 1)),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(group.name, style: theme.textTheme.headlineSmall?.copyWith(fontSize: 25, height: 1.15, fontWeight: FontWeight.w700, color: colors.onTile)),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 40),
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                foregroundColor: colors.onTileMuted,
                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              onPressed: isMember ? () => context.push('/profile/groups/${group.id}/members') : null,
              child: Text(l10n.memberCount(group.memberCount)),
            ),
            if (group.description case final description?)
              Text(description, style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14.5, height: 1.45, color: colors.onTile)),
            const SizedBox(height: Spacing.x3),
            Row(
              children: [
                if (role != GroupRole.removed) ...[
                  CommunityJoinButton(group: group, isMember: isMember, tall: true),
                  const SizedBox(width: Spacing.x2),
                ],
                if (isMember)
                  Expanded(
                    child: TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: const StadiumBorder(),
                        backgroundColor: theme.colorScheme.primaryContainer,
                        foregroundColor: theme.colorScheme.onSurface,
                        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => context.push('/profile/groups/${group.id}/new-thread'),
                      child: Text(l10n.startDiscussion),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
