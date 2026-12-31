import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../network/network_providers.dart';
import '../profile/profile_photo.dart';
import '../search/search_repository.dart';
import '../../core/widgets/load_more_footer.dart';

/// People to put in a group, with a tick box each: a search box for anyone by name, and below it the reader's
/// connections, loading more while scrolling. People in [exclude] are left out. The server decides who joins at
/// once (connections and followers) and who gets a request to join.
class ConnectionsPicker extends ConsumerStatefulWidget {
  const ConnectionsPicker({super.key, required this.selected, required this.onChanged, this.exclude = const {}});

  final Set<String> selected;
  final void Function(String personId, bool chosen) onChanged;
  final Set<String> exclude;

  @override
  ConsumerState<ConnectionsPicker> createState() => _ConnectionsPickerState();
}

class _ConnectionsPickerState extends ConsumerState<ConnectionsPicker> {
  String _query = '';

  /// People ticked from search, kept on screen at the top once the search box is cleared.
  final Map<String, SearchHit> _chosenFromSearch = {};

  void _toggle(String personId, bool chosen, {SearchHit? hit}) {
    if (hit != null) chosen ? _chosenFromSearch[personId] = hit : _chosenFromSearch.remove(personId);
    widget.onChanged(personId, chosen);
  }

  Widget _tile(String id, String name, String? photoPath, {String? detail, SearchHit? hit}) => CheckboxListTile(
        value: widget.selected.contains(id),
        onChanged: (chosen) => setState(() => _toggle(id, chosen ?? false, hit: hit)),
        secondary: ProfileAvatar(photoPath: photoPath, radius: 20),
        title: Text(name),
        subtitle: detail == null ? null : Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final searching = _query.trim().length >= searchMinLength;
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x2),
          sliver: SliverToBoxAdapter(
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l10n.searchPeopleByName),
              textInputAction: TextInputAction.search,
              onChanged: (text) => setState(() => _query = text),
            ),
          ),
        ),
        if (searching) _searchResults(l10n) else ...[
          for (final hit in _chosenFromSearch.values)
            if (!widget.exclude.contains(hit.id))
              SliverToBoxAdapter(child: _tile(hit.id, hit.title, hit.photoPath, detail: hit.detail, hit: hit)),
          _connections(l10n),
        ],
      ],
    );
  }

  Widget _searchResults(AppLocalizations l10n) {
    final myId = ref.watch(authServiceProvider).currentUserId;
    return switch (ref.watch(searchResultsProvider(_query))) {
      AsyncValue(:final value?) => switch ([
          for (final hit in value)
            if (hit.kind == SearchKind.person && hit.id != myId && !widget.exclude.contains(hit.id)) hit,
        ]) {
          final people when people.isEmpty => SliverToBoxAdapter(child: ListTile(title: Text(l10n.searchNoPeople))),
          final people => SliverList.list(children: [
              for (final hit in people) _tile(hit.id, hit.title, hit.photoPath, detail: hit.detail, hit: hit),
            ]),
        },
      AsyncValue(:final error?) => SliverToBoxAdapter(child: ListTile(title: Text(friendlyErrorMessage(error, l10n)))),
      _ => const SliverToBoxAdapter(child: SkeletonList()),
    };
  }

  Widget _connections(AppLocalizations l10n) => switch (ref.watch(myConnectionsProvider)) {
        AsyncValue(:final value?) when value.items.isEmpty =>
          SliverToBoxAdapter(child: ListTile(title: Text(l10n.noConnections))),
        AsyncValue(:final value?) => SliverList.builder(
            itemCount: value.items.length + 1,
            itemBuilder: (context, index) {
              if (index == value.items.length) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 96),
                  child: LoadMoreFooter(
                    hasMore: value.hasMore,
                    error: value.loadMoreError,
                    onLoadMore: ref.read(myConnectionsProvider.notifier).loadMore,
                  ),
                );
              }
              final person = value.items[index];
              if (widget.exclude.contains(person.id) || _chosenFromSearch.containsKey(person.id)) return const SizedBox.shrink();
              return _tile(person.id, person.fullName, person.photoPath);
            },
          ),
        AsyncValue(:final error?) => SliverToBoxAdapter(child: ListTile(title: Text(friendlyErrorMessage(error, l10n)))),
        _ => const SliverToBoxAdapter(child: SkeletonList()),
      };
}
