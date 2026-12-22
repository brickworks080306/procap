import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/procap_top_bar.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_title.dart';
import '../../l10n/app_localizations.dart';
import '../nearby/nearby_view.dart';
import '../questions/qa_view.dart';
import 'feed_repository.dart';
import 'photo_feed_controller.dart';
import 'photo_grid.dart';

/// The Explore tab, as the design: the big "Explore" heading, pills for Map, Communities, Q&A and Companies, then
/// everyone's photo posts as a bento grid of big and small tiles. Tapping a photo opens it full screen.
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: const ProcapTopBar(),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(photoFeedProvider(everyonesPhotos).future).then((_) {}, onError: (_) {}),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: PageTitle(title: l10n.tabExplore, subtitle: l10n.exploreSubtitle),
            ),
            const SliverToBoxAdapter(child: _Shortcuts()),
            ...photoGridSlivers(context, ref, everyonesPhotos, emptyText: l10n.gridEmpty, bento: true),
            // Room to scroll the last row above the floating menu.
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );
  }
}

/// Map (postings nearby), Communities (the groups), Q&A, Companies (by city) and Courses (approved ones), as slim pills
/// with an icon and the name: in one row where there is room; on a phone two rows of two, then Courses across. Each opens on its own page; Back returns here.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void open(String title, Widget view) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: view,
        ),
      ),
    );
    final pills = [
      _Pill(icon: Icons.map_outlined, label: l10n.lensMap, onTap: () => open(l10n.lensMap, const NearbyView())),
      _Pill(icon: Icons.groups_outlined, label: l10n.lensCommunities, onTap: () => context.push('/profile/groups')),
      _Pill(icon: Icons.forum_outlined, label: l10n.lensQa, onTap: () => open(l10n.lensQa, const QaView())),
      _Pill(icon: Icons.apartment_outlined, label: l10n.lensCompanies, onTap: () => context.push('/profile/explore')),
      _Pill(icon: Icons.school_outlined, label: l10n.coursesTitle, onTap: () => context.push('/profile/courses/all')),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3, Spacing.x4, Spacing.x1),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 520
            ? Row(spacing: Spacing.x2, children: pills)
            : Column(
                spacing: Spacing.x2,
                children: [
                  Row(spacing: Spacing.x2, children: pills.sublist(0, 2)),
                  Row(spacing: Spacing.x2, children: pills.sublist(2, 4)),
                  Row(children: pills.sublist(4)),
                ],
              ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.cardTheme.color,
        shape: StadiumBorder(side: BorderSide(color: theme.colorScheme.outlineVariant)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // A 48 dp touch target, however slim the pill looks.
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: Spacing.x1 + 2,
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.primary),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
