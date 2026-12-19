import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import 'companies_providers.dart';
import 'companies_repository.dart';
import 'work_with_us_button.dart';

/// A developer company's page, like a Facebook page: logo, name, followers, Follow and Work with us, about, its
/// running offers and targets (everyone sees them, only its associates join), then its projects.
class CompanyScreen extends ConsumerWidget {
  const CompanyScreen({super.key, required this.companyId});

  final String companyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final company = ref.watch(companyProvider(companyId));
    return Scaffold(
      appBar: AppBar(title: Text(company.value?.name ?? '')),
      body: switch (company) {
        AsyncValue(:final value?) => RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(companyProjectsProvider(companyId));
              ref.invalidate(companyOffersProvider(companyId));
              ref.invalidate(myAssociateStatusProvider(companyId));
              await ref.refresh(companyProvider(companyId).future).then((_) {}, onError: (_) {});
            },
            child: ListView(
              padding: const EdgeInsets.all(Spacing.x4),
              children: [
                CompanyLogo(logoUrl: value.logoUrl, radius: 48),
                const SizedBox(height: Spacing.x3),
                Text(value.name, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: Spacing.x1),
                Text(
                  '${value.city.label(l10n)} · ${l10n.companyFollowers(value.followerCount)}',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Spacing.x4),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: Spacing.x2,
                  runSpacing: Spacing.x2,
                  children: [_FollowCompanyButton(companyId: companyId), WorkWithUsButton(companyId: companyId)],
                ),
                if (value.about case final about?) ...[
                  const SizedBox(height: Spacing.x4),
                  Text(about, style: theme.textTheme.bodyLarge),
                ],
                ...switch (ref.watch(companyOffersProvider(companyId))) {
                  AsyncValue(:final value?) when value.isEmpty => const [],
                  AsyncValue(:final value?) => [
                      const SizedBox(height: Spacing.x6),
                      Text(l10n.companyOffers, style: theme.textTheme.titleMedium),
                      for (final offer in value)
                        _OfferCard(
                          companyId: companyId,
                          offer: offer,
                          isAssociate: ref.watch(myAssociateStatusProvider(companyId)).value == AssociateStatus.active,
                        ),
                    ],
                  AsyncValue(:final error?) => [const SizedBox(height: Spacing.x6), Text(friendlyErrorMessage(error, l10n))],
                  _ => const [],
                },
                const SizedBox(height: Spacing.x6),
                Text(l10n.companyProjects, style: theme.textTheme.titleMedium),
                ...switch (ref.watch(companyProjectsProvider(companyId))) {
                  AsyncValue(:final value?) when value.isEmpty => [Text(l10n.companyNoProjects)],
                  AsyncValue(:final value?) => [
                      for (final project in value)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.apartment),
                          title: Text(project.name),
                          subtitle: project.locality == null ? null : Text(project.locality!),
                        ),
                    ],
                  AsyncValue(:final error?) => [Text(friendlyErrorMessage(error, l10n))],
                  _ => [const SkeletonList()],
                },
              ],
            ),
          ),
        AsyncValue(:final error?) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(companyProvider(companyId)),
              child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
            ),
          ),
        AsyncValue(hasValue: true) => Center(child: Text(l10n.companyNotFound)),
        _ => const SkeletonList(),
      },
    );
  }
}

/// A company's logo, or a building icon until it has one.
class CompanyLogo extends StatelessWidget {
  const CompanyLogo({super.key, required this.logoUrl, this.radius = 24});

  final String? logoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final logoUrl = this.logoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: colorScheme.surfaceContainerHighest,
      foregroundImage: logoUrl == null ? null : NetworkImage(logoUrl),
      child: Icon(Icons.business, size: radius, color: colorScheme.onSurfaceVariant),
    );
  }
}

/// Follow or Following, the page's one main action.
class _FollowCompanyButton extends ConsumerStatefulWidget {
  const _FollowCompanyButton({required this.companyId});

  final String companyId;

  @override
  ConsumerState<_FollowCompanyButton> createState() => _FollowCompanyButtonState();
}

class _FollowCompanyButtonState extends ConsumerState<_FollowCompanyButton> {
  bool _busy = false;

  Future<void> _toggle(bool following) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final userId = ref.read(authServiceProvider).currentUserId;
    if (userId == null) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(companiesRepositoryProvider);
      await (following ? repository.unfollow(widget.companyId, userId) : repository.follow(widget.companyId));
      if (!mounted) return;
      ref.invalidate(isFollowingCompanyProvider(widget.companyId));
      ref.invalidate(companyProvider(widget.companyId));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final following = ref.watch(isFollowingCompanyProvider(widget.companyId)).value;
    final icon = _busy ? const ButtonSpinner() : Icon(following == true ? Icons.check : Icons.add);
    final label = Text(following == true ? l10n.followingButton : l10n.followButton);
    final onPressed = following == null || _busy ? null : () => _toggle(following);
    return following == true
        ? OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label)
        : FilledButton.icon(onPressed: onPressed, icon: icon, label: label);
  }
}

/// One running incentive or target, with "I'm in" as its action for the company's associates.
class _OfferCard extends ConsumerStatefulWidget {
  const _OfferCard({required this.companyId, required this.offer, required this.isAssociate});

  final String companyId;
  final CompanyOffer offer;
  final bool isAssociate;

  @override
  ConsumerState<_OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends ConsumerState<_OfferCard> {
  bool _busy = false;

  Future<void> _toggle() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final userId = ref.read(authServiceProvider).currentUserId;
    if (userId == null) return;
    setState(() => _busy = true);
    try {
      final repository = ref.read(companiesRepositoryProvider);
      await (widget.offer.optedIn ? repository.optOut(widget.offer.id, userId) : repository.optIn(widget.offer.id));
      if (mounted) ref.invalidate(companyOffersProvider(widget.companyId));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offer = widget.offer;
    final kind = switch (offer.kind) { OfferKind.incentive => l10n.offerIncentive, OfferKind.target => l10n.offerTarget };
    final icon = _busy ? const ButtonSpinner() : Icon(offer.optedIn ? Icons.check : Icons.thumb_up_alt_outlined);
    final label = Text(offer.optedIn ? l10n.youAreInButton : l10n.imInButton);
    return Card(
      margin: const EdgeInsets.only(top: Spacing.x3),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.x4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$kind · ${l10n.offerTill(MaterialLocalizations.of(context).formatMediumDate(offer.endsOn))}',
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
            const SizedBox(height: Spacing.x1),
            Text(offer.title, style: theme.textTheme.titleMedium),
            if (offer.details case final details?) ...[const SizedBox(height: Spacing.x1), Text(details)],
            const SizedBox(height: Spacing.x3),
            if (offer.optedIn)
              OutlinedButton.icon(onPressed: _busy ? null : _toggle, icon: icon, label: label)
            else if (widget.isAssociate)
              FilledButton.icon(onPressed: _busy ? null : _toggle, icon: icon, label: label)
            else
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline),
                label: Text(l10n.offerAssociatesOnly),
              ),
          ],
        ),
      ),
    );
  }
}
