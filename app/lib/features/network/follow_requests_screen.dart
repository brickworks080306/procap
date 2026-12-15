import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import 'connections_repository.dart';
import 'network_providers.dart';
import 'network_screen.dart';

/// People asking to follow my private account, like Instagram's Follow requests: Accept or Delete on each row.
class FollowRequestsScreen extends ConsumerStatefulWidget {
  const FollowRequestsScreen({super.key});

  @override
  ConsumerState<FollowRequestsScreen> createState() => _FollowRequestsScreenState();
}

class _FollowRequestsScreenState extends ConsumerState<FollowRequestsScreen> {
  /// Deleted on screen; each is sent once its Undo bar closes.
  final Set<String> _deleted = {};

  Future<void> _accept(String personId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(connectionsRepositoryProvider).approveFollowRequest(personId);
      ref.invalidate(followRequestsProvider);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  void _delete(String personId) {
    final repository = ref.read(connectionsRepositoryProvider);
    sendAfterUndo(
      context,
      AppLocalizations.of(context).requestDeleted,
      onHide: () => setState(() => _deleted.add(personId)),
      onRestore: () {
        if (mounted) setState(() => _deleted.remove(personId));
      },
      send: () => repository.declineFollowRequest(personId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final note = Theme.of(context).textTheme.bodyLarge;
    final requests = ref.watch(followRequestsProvider);
    final waiting = [...?requests.value?.items.where((person) => !_deleted.contains(person.id))];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.followRequests)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(followRequestsProvider.future).then((_) {}, onError: (_) {}),
        child: switch (requests) {
          AsyncValue(:final value?) when waiting.isNotEmpty => ListView.builder(
              padding: const EdgeInsets.only(bottom: Spacing.x8),
              itemCount: waiting.length + 1,
              itemBuilder: (context, index) {
                if (index == waiting.length) {
                  return LoadMoreFooter(
                    hasMore: value.hasMore,
                    error: value.loadMoreError,
                    onLoadMore: ref.read(followRequestsProvider.notifier).loadMore,
                  );
                }
                final person = waiting[index];
                return PersonRow(
                  person: person,
                  actions: Row(
                    children: [
                      Expanded(child: FilledButton(onPressed: () => _accept(person.id), child: Text(l10n.acceptButton))),
                      const SizedBox(width: Spacing.x2),
                      Expanded(child: OutlinedButton(onPressed: () => _delete(person.id), child: Text(l10n.declineButton))),
                    ],
                  ),
                );
              },
            ),
          // A ListView still, so pull to refresh works on the empty and error notes too.
          AsyncValue(hasValue: true) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [Text(l10n.followRequestsEmpty, style: note, textAlign: TextAlign.center)],
            ),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: note, textAlign: TextAlign.center),
                Center(child: TextButton(onPressed: () => ref.invalidate(followRequestsProvider), child: Text(l10n.tryAgain))),
              ],
            ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}
