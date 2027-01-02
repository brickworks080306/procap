import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_sheet.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post_card.dart';
import 'nearby_repository.dart';

/// What one post is; the Map's filters use the plural.
String listingKindLabel(AppLocalizations l10n, ListingKind kind) => switch (kind) {
      ListingKind.listing => l10n.placeKindListing,
      ListingKind.visit => l10n.placeKindVisit,
      ListingKind.rental => l10n.placeKindRental,
    };

/// A small overview of the postings at a tapped pin, closest first. Tapping one opens the whole post.
Future<void> showNearbyOverview(BuildContext context, List<NearbyPost> items) => showAppSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.6),
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: Spacing.x6),
            itemBuilder: (_, index) => _Overview(
              item: items[index],
              onOpen: () {
                Navigator.of(sheet).pop();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _PostPage(item: items[index])));
              },
            ),
          ),
        ),
      ),
    );

class _Overview extends StatelessWidget {
  const _Overview({required this.item, required this.onOpen});

  final NearbyPost item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final post = item.post;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.x3,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.x3,
          children: [
            if (post.photos.firstOrNull case final photo?)
              ClipRRect(
                borderRadius: BorderRadius.circular(Radii.element),
                child: Image.network(
                  photo.previewUrl,
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.square(dimension: 88, child: Icon(Icons.image_outlined)),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.x1,
                children: [
                  Text(post.companyName ?? post.authorName, style: theme.textTheme.titleMedium),
                  _Facts(item: item),
                  if (post.body case final body?)
                    Text(body, style: theme.textTheme.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: onOpen,
          icon: const Icon(Icons.article_outlined),
          label: Text(AppLocalizations.of(context).seePost),
        ),
      ],
    );
  }
}

/// The whole post, opened from its overview.
class _PostPage extends StatelessWidget {
  const _PostPage({required this.item});

  final NearbyPost item;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).postTitle)),
        body: ListView(children: [NearbyTile(item: item)]),
      );
}

/// Kind, price, area and distance, for those the posting has.
class _Facts extends StatelessWidget {
  const _Facts({required this.item});

  final NearbyPost item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final km = NumberFormat('0.0', Localizations.localeOf(context).toLanguageTag()).format(item.distanceMetres / 1000);
    return Wrap(
      spacing: Spacing.x2,
      runSpacing: Spacing.x1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (item.kind case final kind?) Chip(label: Text(listingKindLabel(l10n, kind)), visualDensity: VisualDensity.compact),
        if (item.pricePaise case final price?)
          Text(
            NumberFormat.compactSimpleCurrency(locale: 'en_IN', name: 'INR').format(price / 100),
            style: theme.textTheme.titleMedium,
          ),
        if (item.locality case final locality?) Text(locality, style: theme.textTheme.bodySmall),
        Text(l10n.distanceKm(km), style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// A nearby posting: kind, price, locality and distance on top, then the post itself.
class NearbyTile extends StatelessWidget {
  const NearbyTile({super.key, required this.item});

  final NearbyPost item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3, Spacing.x4, 0),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3, Spacing.x4, 0),
              child: _Facts(item: item),
            ),
            PostCard(post: item.post, feedTag: null),
          ],
        ),
      ),
    );
  }
}
