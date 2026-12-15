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
import 'connect_button.dart';
import 'connections_repository.dart';
import 'network_providers.dart';
import '../../core/widgets/load_more_footer.dart';

/// My network, like Facebook's Friends screen: requests to answer, people you may know, companies in the city, then
/// my connections.
class NetworkScreen extends ConsumerWidget {
  const NetworkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final requests = ref.watch(connectionRequestsProvider).value ?? const [];
    final suggestions = ref.watch(connectionSuggestionsProvider);
    final connections = ref.watch(myConnectionsProvider);
    final connected = connections.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myNetwork)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(connectionRequestsProvider);
          ref.invalidate(connectionSuggestionsProvider);
          ref.invalidate(cityCompaniesProvider);
          await ref.refresh(myConnectionsProvider.future).then((_) {}, onError: (_) {});
        },
        child: ListView(
          children: [
            if (requests.isNotEmpty) ...[
              _Heading(l10n.connectionRequests),
              for (final person in requests) _RequestRow(person: person),
            ],
            _Heading(l10n.peopleYouMayKnow),
            ...switch (suggestions) {
              AsyncValue(:final value?) when value.isEmpty => [_Note(l10n.noSuggestions)],
              AsyncValue(:final value?) => [for (final person in value) _SuggestionRow(person: person)],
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
            _Heading(l10n.myConnections),
            ...switch (connections) {
              AsyncValue(:final value?) when value.items.isEmpty => [_Note(l10n.noConnections)],
              AsyncValue(:final value?) => [for (final person in value.items) PersonRow(person: person)],
              AsyncValue(:final error?) => [
                  _Note(friendlyErrorMessage(error, l10n)),
                  TextButton(onPressed: () => ref.invalidate(myConnectionsProvider), child: Text(l10n.tryAgain)),
                ],
              _ => [const SkeletonList()],
            },
            if (connected != null)
              LoadMoreFooter(
                hasMore: connected.hasMore,
                error: connected.loadMoreError,
                onLoadMore: ref.read(myConnectionsProvider.notifier).loadMore,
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

/// A request to answer: Accept or Delete, like Facebook's Confirm and Delete.
class _RequestRow extends ConsumerWidget {
  const _RequestRow({required this.person});

  final NetworkPerson person;

  Future<void> _answer(BuildContext context, WidgetRef ref, {required bool accept}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(connectionsRepositoryProvider);
    try {
      await (accept ? repository.accept(person.id) : repository.remove(person.id));
      if (context.mounted) refreshNetwork(ref, person.id);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PersonRow(
      person: person,
      actions: Row(
        children: [
          Expanded(child: FilledButton(onPressed: () => _answer(context, ref, accept: true), child: Text(l10n.acceptButton))),
          const SizedBox(width: Spacing.x2),
          Expanded(child: OutlinedButton(onPressed: () => _answer(context, ref, accept: false), child: Text(l10n.declineButton))),
        ],
      ),
    );
  }
}

/// Suggestions are never linked yet, so their button is always Connect (no status lookup per row).
/// Once asked, the person leaves the list.
class _SuggestionRow extends ConsumerWidget {
  const _SuggestionRow({required this.person});

  final NetworkPerson person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PersonRow(
      person: person,
      actions: FilledButton.icon(
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            await ref.read(connectionsRepositoryProvider).request(person.id);
            if (context.mounted) refreshNetwork(ref, person.id);
          } catch (error) {
            messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
          }
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l10n.connectButton),
      ),
    );
  }
}
