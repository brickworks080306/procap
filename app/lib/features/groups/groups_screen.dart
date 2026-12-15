import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_providers.dart';
import 'community_cover.dart';
import 'community_group.dart';
import 'community_join_button.dart';
import 'groups_providers.dart';

/// Communities, as in the design: Create a community, search, your communities as big cover tiles, then the
/// biggest communities in your city, each with Join.
class GroupsScreen extends ConsumerStatefulWidget {
  const GroupsScreen({super.key});

  @override
  ConsumerState<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends ConsumerState<GroupsScreen> {
  String _query = '';

  bool _matches(CommunityGroup group) => group.name.toLowerCase().contains(_query.trim().toLowerCase());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mine = ref.watch(myGroupsProvider);
    final city = ref.watch(myProfileProvider).value?.city;
    final cityGroups = ref.watch(cityGroupsProvider);
    final myIds = {for (final group in mine.value ?? const <CommunityGroup>[]) group.id};
    final discover = cityGroups.value;
    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myGroupsProvider);
          await ref.refresh(cityGroupsProvider.future).then((_) {}, onError: (_) {});
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: Spacing.x8 * 3),
          children: [
            PageTitle(title: l10n.lensCommunities, subtitle: l10n.communitiesSubtitle),
            const _CreateCommunityButton(),
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.x6 - 2, Spacing.x3, Spacing.x6 - 2, 0),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchCommunities,
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: theme.colorScheme.outlineVariant)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: theme.colorScheme.outlineVariant)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: theme.colorScheme.onSurface, width: 2)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x3),
                ),
              ),
            ),
            _RowHeading(l10n.yourCommunities, trailing: mine.value == null ? null : l10n.communitiesJoined(mine.value!.length)),
            switch (mine) {
              AsyncValue(:final value?) when value.isEmpty => _Note(l10n.joinCommunityHint),
              AsyncValue(:final value?) => _JoinedRow(groups: value),
              AsyncValue(:final error?) => _Note(friendlyErrorMessage(error, l10n)),
              _ => const SkeletonList(rows: 1),
            },
            _RowHeading(city == null ? l10n.lensCommunities : l10n.communitiesInCity(city.label(l10n))),
            ...switch (cityGroups) {
              AsyncValue(:final value?) => switch (value.items.where(_matches).toList()) {
                  final list when list.isEmpty => [_Note(l10n.noCommunitiesMatch)],
                  final list => [for (final group in list) CommunityCard(group: group, isMember: myIds.contains(group.id))],
                },
              AsyncValue(:final error?) => [_Note(friendlyErrorMessage(error, l10n))],
              _ => [const SkeletonList()],
            },
            if (discover != null)
              LoadMoreFooter(
                hasMore: discover.hasMore,
                error: discover.loadMoreError,
                onLoadMore: ref.read(cityGroupsProvider.notifier).loadMore,
              ),
          ],
        ),
      ),
    );
  }
}

/// The dashed "+ Create a community" pill.
class _CreateCommunityButton extends ConsumerWidget {
  const _CreateCommunityButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x6 - 2, Spacing.x3, Spacing.x6 - 2, 0),
      child: CustomPaint(
        painter: _DashedStadium(color: theme.colorScheme.onSurfaceVariant),
        child: TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
          onPressed: () => context.push('/profile/groups/new'),
          icon: const Icon(Icons.add),
          label: Text(AppLocalizations.of(context).createCommunity),
        ),
      ),
    );
  }
}

class _DashedStadium extends CustomPainter {
  const _DashedStadium({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2)));
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 9) {
        canvas.drawPath(metric.extractPath(start, start + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadium oldDelegate) => oldDelegate.color != color;
}

/// Your communities as a sideways row of big square covers with their names.
class _JoinedRow extends StatelessWidget {
  const _JoinedRow({required this.groups});

  final List<CommunityGroup> groups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
        itemCount: groups.length,
        separatorBuilder: (context, index) => const SizedBox(width: Spacing.x3 - 1),
        itemBuilder: (context, index) {
          final group = groups[index];
          return SizedBox(
            width: 108,
            child: InkWell(
              borderRadius: BorderRadius.circular(Radii.card),
              onTap: () => context.push('/profile/groups/${group.id}'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox.square(dimension: 108, child: CommunityCover(groupId: group.id, photoUrl: group.coverUrl, radius: 21)),
                  const SizedBox(height: Spacing.x1 + 2),
                  Text(
                    group.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5, height: 1.25, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A community in a list: cover, name, member count and Join; tap to open it.
class CommunityCard extends StatelessWidget {
  const CommunityCard({super.key, required this.group, required this.isMember});

  final CommunityGroup group;
  final bool isMember;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = ProcapColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x3 - 1),
      child: Material(
        color: colors.tile,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card + 1)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/profile/groups/${group.id}'),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x3),
            child: Row(
              children: [
                SizedBox.square(dimension: 56, child: CommunityCover(groupId: group.id, photoUrl: group.coverUrl)),
                const SizedBox(width: Spacing.x3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(group.name, style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.25, color: colors.onTile)),
                      const SizedBox(height: 2),
                      Text(l10n.memberCount(group.memberCount), style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onTileMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: Spacing.x2),
                CommunityJoinButton(group: group, isMember: isMember),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RowHeading extends StatelessWidget {
  const _RowHeading(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x6 - 2, Spacing.x6, Spacing.x6 - 2, Spacing.x3),
      child: Row(
        children: [
          Expanded(child: Semantics(header: true, child: Text(text, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)))),
          if (trailing case final trailing?)
            Text(trailing, style: TextStyle(fontFamily: procapMono, fontSize: 12, color: theme.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.x6 - 2, vertical: Spacing.x2),
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      );
}
