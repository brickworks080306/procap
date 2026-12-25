import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../profile/city.dart';
import '../profile/profile_providers.dart';
import 'companies_providers.dart';
import 'company_screen.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/empty_state.dart';

/// Explore a city: its companies and their projects, 20 at a time. Opens on the reader's own city.
class ExploreCityScreen extends ConsumerStatefulWidget {
  const ExploreCityScreen({super.key});

  @override
  ConsumerState<ExploreCityScreen> createState() => _ExploreCityScreenState();
}

class _ExploreCityScreenState extends ConsumerState<ExploreCityScreen> {
  City? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final city = _chosen ?? ref.watch(myProfileProvider).value?.city ?? City.jaipur;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.exploreCities),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56 + kTextTabBarHeight),
            child: Column(
              children: [
                // Six cities: one row that scrolls sideways, all built at once.
                SizedBox(
                  height: 56,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
                    child: Row(
                      children: [
                        for (final option in City.values.where((option) => option != City.other))
                          Padding(
                            padding: const EdgeInsets.only(right: Spacing.x2),
                            child: ChoiceChip(
                              label: Text(option.label(l10n)),
                              selected: option == city,
                              onSelected: (_) => setState(() => _chosen = option),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                TabBar(tabs: [Tab(text: l10n.companiesTab), Tab(text: l10n.projectsTab)]),
              ],
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _PagedList(
              list: ref.watch(directoryCompaniesProvider(city)),
              empty: l10n.noCityCompanies,
              onRetry: () => ref.invalidate(directoryCompaniesProvider(city)),
              onLoadMore: ref.read(directoryCompaniesProvider(city).notifier).loadMore,
              itemBuilder: (company) => ListTile(
                leading: CompanyLogo(logoUrl: company.logoUrl),
                title: Text(company.name),
                subtitle: Text(l10n.companyFollowers(company.followerCount)),
                onTap: () => context.push('/profile/companies/${company.id}'),
              ),
            ),
            _PagedList(
              list: ref.watch(directoryProjectsProvider(city)),
              empty: l10n.noCityProjects,
              onRetry: () => ref.invalidate(directoryProjectsProvider(city)),
              onLoadMore: ref.read(directoryProjectsProvider(city).notifier).loadMore,
              itemBuilder: (project) => ListTile(
                leading: const Icon(Icons.apartment),
                title: Text(project.name),
                subtitle: Text([project.companyName, ?project.locality].join(' · ')),
                onTap: () => context.push('/profile/companies/${project.companyId}'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list that loads its next page when scrolled to the end, with empty, error and loading states.
class _PagedList<T> extends StatelessWidget {
  const _PagedList({
    required this.list,
    required this.empty,
    required this.onRetry,
    required this.onLoadMore,
    required this.itemBuilder,
  });

  final AsyncValue<PagedList<T>> list;
  final String empty;
  final VoidCallback onRetry;
  final VoidCallback onLoadMore;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (list) {
      AsyncValue(:final value?) when value.items.isEmpty => Center(child: EmptyState(icon: Icons.location_city_outlined, text: empty)),
      AsyncValue(:final value?) => ListView.builder(
          itemCount: value.items.length + 1,
          itemBuilder: (context, index) {
            if (index < value.items.length) return itemBuilder(value.items[index]);
            return LoadMoreFooter(hasMore: value.hasMore, error: value.loadMoreError, onLoadMore: onLoadMore);
          },
        ),
      AsyncValue(:final error?) => Center(
          child: TextButton(onPressed: onRetry, child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}')),
        ),
      _ => const SkeletonList(),
    };
  }
}
