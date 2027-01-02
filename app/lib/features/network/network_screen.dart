import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../companies/companies_providers.dart';
import '../companies/company_screen.dart';
import '../profile/profile_photo.dart';
import 'follow_button.dart';
import 'network_repository.dart';
import 'network_providers.dart';
import '../../core/widgets/load_more_footer.dart';

/// My network, like Facebook's Friends screen: people you may know, companies in the city, then my friends.
class NetworkScreen extends ConsumerWidget {
  const NetworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final suggestions = ref.watch(peopleYouMayKnowProvider);
    final friends = ref.watch(myFriendsProvider);
    final loadedFriends = friends.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myNetwork)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(peopleYouMayKnowProvider);
          ref.invalidate(cityCompaniesProvider);
          await ref.refresh(myFriendsProvider.future).then((_) {}, onError: (_) {});
        },
        child: ListView(
          children: [
            _Heading(l10n.peopleYouMayKnow),
            ...switch (suggestions) {
              AsyncValue(:final value?) when value.isEmpty => [_Note(l10n.noSuggestions)],
              AsyncValue(:final value?) => [for (final person in value) PersonRow(person: person, actions: FollowButton(personId: person.id, following: false))],
              AsyncValue(:final error?) => [_Note(friendlyErrorMessage(error, l10n))],
              _ => [const SkeletonList()],
            },
            _Heading(l10n.companiesInYourCity),
            ...switch (ref.watch(cityCompaniesProvider)) {
              AsyncValue(:final value?) when value.isEmpty => [_Note(l10n.noCityCompanies)],
              AsyncValue(:final value?) => [
                  for (final company in value)
                    ListTile(
                      leading: CompanyLogo(logoUrl: company.logoUrl),
                      title: Text(company.name),
                      subtitle: Text(l10n.companyFollowers(company.followerCount)),
                      onTap: () => context.push('/profile/companies/${company.id}'),
                    ),
                ],
              AsyncValue(:final error?) => [_Note(friendlyErrorMessage(error, l10n))],
              _ => [const SkeletonList()],
            },
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: () => context.push('/profile/explore'),
                  icon: const Icon(Icons.travel_explore),
                  label: Text(l10n.exploreCities),
                ),
                TextButton.icon(
                  onPressed: () => context.push('/profile/friends-map'),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(l10n.friendsMap),
                ),
              ],
            ),
            _Heading(l10n.myFriends),
            ...switch (friends) {
              AsyncValue(:final value?) when value.items.isEmpty => [_Note(l10n.noFriends)],
              AsyncValue(:final value?) => [for (final person in value.items) PersonRow(person: person)],
              AsyncValue(:final error?) => [
                  _Note(friendlyErrorMessage(error, l10n)),
                  TextButton(onPressed: () => ref.invalidate(myFriendsProvider), child: Text(l10n.tryAgain)),
                ],
              _ => [const SkeletonList()],
            },
            if (loadedFriends != null)
              LoadMoreFooter(
                hasMore: loadedFriends.hasMore,
                error: loadedFriends.loadMoreError,
                onLoadMore: ref.read(myFriendsProvider.notifier).loadMore,
              ),
            const SizedBox(height: Spacing.x8),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x6, Spacing.x4, Spacing.x2),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x2),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      );
}

/// Photo, name and "City · Company"; tap to open the profile.
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.person, this.actions});

  final NetworkPerson person;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final details = [person.city.label(l10n), ?person.companyName].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: ProfileAvatar(photoPath: person.photoPath, radius: 24),
          title: Text(person.fullName),
          subtitle: Text(details),
          onTap: () => context.push('/profile/people/${person.id}'),
        ),
        if (actions case final actions?)
          Padding(padding: const EdgeInsets.fromLTRB(Spacing.x4 + 48 + Spacing.x4, 0, Spacing.x4, Spacing.x2), child: actions),
      ],
    );
  }
}
