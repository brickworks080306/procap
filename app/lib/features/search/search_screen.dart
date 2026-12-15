import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../chat/shared_post_card.dart';
import '../feed/feed_screen.dart';
import '../levels/person_level.dart';
import '../profile/city.dart';
import '../questions/question.dart';
import '../questions/question_screen.dart';
import 'search_repository.dart';

/// Search everything, from the top bar's search button: a box at the top, then what matches,
/// grouped as people, companies, communities, hashtags, questions and posts. Each opens its own page. Before typing,
/// Explore cities is one tap away.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _box = TextEditingController();
  Timer? _pause;

  /// What is searched: the box's text once typing pauses, so each key press does not ask the server.
  String _query = '';

  @override
  void dispose() {
    _pause?.cancel();
    _box.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 350), () => setState(() => _query = text.trim()));
    // Show or hide the clear button straight away.
    setState(() {});
  }

  void _clear() {
    _pause?.cancel();
    _box.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _box,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _typed,
          onSubmitted: (text) {
            _pause?.cancel();
            setState(() => _query = text.trim());
          },
          decoration: InputDecoration(
            hintText: l10n.searchEverythingHint,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _box.text.isEmpty ? null : IconButton(tooltip: l10n.clearSearch, icon: const Icon(Icons.close), onPressed: _clear),
            contentPadding: const EdgeInsets.symmetric(vertical: Spacing.x2),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(99)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
          ),
        ),
        actions: const [SizedBox(width: Spacing.x4)],
      ),
      body: _query.length < searchMinLength ? _BeforeSearch(typed: _query.isNotEmpty) : _Results(query: _query),
    );
  }
}

/// Before there is enough to search: a hint, and Explore cities (what this button opened before).
class _BeforeSearch extends StatelessWidget {
  const _BeforeSearch({required this.typed});

  /// Something is typed, but not enough yet.
  final bool typed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: Spacing.x4),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x6, 0, Spacing.x6, Spacing.x4),
          child: Text(typed ? l10n.searchTypeMore : l10n.searchIntro, style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
        ListTile(
          minTileHeight: 56,
          leading: const _Bubble(icon: Icons.location_city),
          title: Text(l10n.exploreCities, style: theme.textTheme.titleMedium),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/profile/explore'),
        ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final results = ref.watch(searchResultsProvider(query));
    return switch (results) {
      AsyncValue(:final value?) when value.isEmpty => ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [Text(l10n.searchNothingFound(query), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center)],
        ),
      AsyncValue(:final value?) => ListView(
          padding: const EdgeInsets.only(bottom: Spacing.x8),
          children: [
            for (final kind in SearchKind.values)
              if (value.where((hit) => hit.kind == kind).toList() case final hits when hits.isNotEmpty) ...[
                _Heading(kind),
                for (final hit in hits) _HitRow(hit: hit),
              ],
          ],
        ),
      AsyncValue(:final error?) => ListView(
          padding: const EdgeInsets.all(Spacing.x6),
          children: [
            Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge),
            TextButton.icon(onPressed: () => ref.invalidate(searchResultsProvider(query)), icon: const Icon(Icons.refresh), label: Text(l10n.tryAgain)),
          ],
        ),
      _ => const SkeletonList(),
    };
  }
}

const _icons = {
  SearchKind.person: Icons.person_outline,
  SearchKind.company: Icons.apartment,
  SearchKind.community: Icons.groups_outlined,
  SearchKind.hashtag: Icons.tag,
  SearchKind.question: Icons.forum_outlined,
  SearchKind.post: Icons.notes,
};

class _Heading extends StatelessWidget {
  const _Heading(this.kind);

  final SearchKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (kind) {
      SearchKind.person => l10n.searchPeople,
      SearchKind.company => l10n.searchCompanies,
      SearchKind.community => l10n.lensCommunities,
      SearchKind.hashtag => l10n.searchHashtags,
      SearchKind.question => l10n.searchQuestions,
      SearchKind.post => l10n.searchPosts,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, Spacing.x1),
      child: Semantics(
        header: true,
        child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
      ),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow({required this.hit});

  final SearchHit hit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final city = cityLabel(hit.city, l10n);
    final amount = hit.amount ?? 0;
    final subtitle = switch (hit.kind) {
      SearchKind.person => [?hit.detail, ?city].join(' · '),
      SearchKind.company => [?city, l10n.companyFollowers(amount)].join(' · '),
      SearchKind.community => [?city, l10n.memberCount(amount)].join(' · '),
      SearchKind.hashtag => '',
      SearchKind.question => [if (hit.detail case final topic?) QaTopic.fromValue(topic).label(l10n), l10n.answerCount(amount)].join(' · '),
      SearchKind.post => l10n.likeCount(amount),
    };
    return ListTile(
      minTileHeight: 56,
      leading: hit.kind == SearchKind.person
          ? LevelPhoto(personId: hit.id, name: hit.title, photoPath: hit.photoPath, size: 40)
          : _Bubble(icon: _icons[hit.kind]!),
      title: Text(hit.kind == SearchKind.hashtag ? '#${hit.title}' : hit.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => _open(context),
    );
  }

  void _open(BuildContext context) {
    void page(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    switch (hit.kind) {
      case SearchKind.person:
        context.push('/people/${hit.id}');
      case SearchKind.company:
        context.push('/profile/companies/${hit.id}');
      case SearchKind.community:
        context.push('/profile/groups/${hit.id}');
      case SearchKind.hashtag:
        page(TagScreen(tag: hit.id));
      case SearchKind.question:
        page(QuestionScreen(questionId: hit.id));
      case SearchKind.post:
        page(SharedPostScreen(postId: hit.id));
    }
  }
}

/// A round soft-blue badge with an icon, for rows that have no photo.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CircleAvatar(radius: 20, backgroundColor: colors.primaryContainer, child: Icon(icon, size: 20, color: colors.primary));
  }
}
