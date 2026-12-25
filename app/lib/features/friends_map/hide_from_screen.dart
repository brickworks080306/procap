import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../network/network_providers.dart';
import '../profile/profile_photo.dart';
import 'friends_map_repository.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/empty_state.dart';

final _hiddenFromProvider = FutureProvider.autoDispose<Set<String>>((ref) => ref.watch(friendsMapRepositoryProvider).hiddenFrom());

/// My connections, each with a switch: on means they never see my area on the friends map.
class HideFromScreen extends ConsumerStatefulWidget {
  const HideFromScreen({super.key});

  @override
  ConsumerState<HideFromScreen> createState() => _HideFromScreenState();
}

class _HideFromScreenState extends ConsumerState<HideFromScreen> {
  /// Changes shown at once, before the server confirms them.
  final Map<String, bool> _changed = {};

  Future<void> _set(String personId, bool hide) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _changed[personId] = hide);
    try {
      await ref.read(friendsMapRepositoryProvider).hideFrom(personId, hide: hide);
    } catch (error) {
      if (mounted) setState(() => _changed.remove(personId));
      messenger.showSnackBar(SnackBar(content: Text('${l10n.choiceNotSaved} ${friendlyErrorMessage(error, l10n)}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hidden = ref.watch(_hiddenFromProvider);
    final connections = ref.watch(myConnectionsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.hideMyArea)),
      body: switch ((hidden, connections)) {
        (AsyncValue(hasValue: true), AsyncValue(value: final people?)) when people.items.isEmpty =>
          Center(child: EmptyState(icon: Icons.people_outline_rounded, text: l10n.noConnections)),
        (AsyncValue(value: final hiddenFrom?), AsyncValue(value: final people?)) => ListView.builder(
            itemCount: people.items.length + 1,
            itemBuilder: (context, index) {
              if (index == people.items.length) {
                return LoadMoreFooter(
                  hasMore: people.hasMore,
                  error: people.loadMoreError,
                  onLoadMore: ref.read(myConnectionsProvider.notifier).loadMore,
                );
              }
              final person = people.items[index];
              return SwitchListTile(
                secondary: ProfileAvatar(photoPath: person.photoPath, radius: 20),
                title: Text(person.fullName),
                subtitle: Text(l10n.hiddenOnMap),
                value: _changed[person.id] ?? hiddenFrom.contains(person.id),
                onChanged: (hide) => _set(person.id, hide),
              );
            },
          ),
        (AsyncValue(:final error?), _) || (_, AsyncValue(:final error?)) => Center(
            child: TextButton(
              onPressed: () {
                ref.invalidate(_hiddenFromProvider);
                ref.invalidate(myConnectionsProvider);
              },
              child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
            ),
          ),
        _ => const SkeletonList(),
      },
    );
  }
}
