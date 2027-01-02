import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import 'follow_button.dart';
import 'network_providers.dart';

/// Someone's Followers or Following list, like Instagram's: newest first, a person per row with a Follow button; tap one
/// to open their profile.
class FollowListScreen extends ConsumerWidget {
  const FollowListScreen({super.key, required this.personId, required this.followers});

  final String personId;

  /// True for the people who follow them, false for the people they follow.
  final bool followers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = followListProvider((personId: personId, followers: followers));
    final people = ref.watch(provider);
    final me = ref.watch(authServiceProvider).currentUserId;
    return Scaffold(
      appBar: AppBar(title: Text(followers ? l10n.followersLabel : l10n.followingLabel)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: switch (people) {
          // Built a row at a time as it scrolls: a list of followers can run to thousands.
          AsyncValue(:final value?) when value.items.isNotEmpty => ListView.builder(
              padding: const EdgeInsets.only(bottom: Spacing.x8),
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) {
                if (index == value.items.length) {
                  return LoadMoreFooter(hasMore: value.hasMore, error: value.loadMoreError, onLoadMore: ref.read(provider.notifier).loadMore);
                }
                final person = value.items[index];
                return ListTile(
                  leading: ProfileAvatar(photoPath: person.photoPath, radius: 24),
                  title: Text(person.fullName),
                  subtitle: Text([person.city.label(l10n), ?person.companyName].join(' · ')),
                  trailing: person.id == me ? null : FollowButton(personId: person.id, following: person.followedByMe),
                  onTap: () => context.push('/profile/people/${person.id}'),
                );
              },
            ),
          // A ListView still, so pull to refresh works on the empty and error notes too.
          AsyncValue(hasValue: true) => ListView(children: [_Note(followers ? l10n.noFollowers : l10n.noFollowing)]),
          AsyncValue(:final error?) => ListView(
              children: [
                _Note(friendlyErrorMessage(error, l10n)),
                Center(child: TextButton(onPressed: () => ref.invalidate(provider), child: Text(l10n.tryAgain))),
              ],
            ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(Spacing.x6),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge, textAlign: TextAlign.center),
      );
}
