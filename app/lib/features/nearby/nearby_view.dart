import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:maplibre_gl/maplibre_gl.dart' show LatLng;

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../feed/post_card.dart';
import '../friends_map/friends_map_repository.dart';
import 'nearby_map.dart';
import 'nearby_repository.dart';

/// Where the reader is (rounded to about a kilometre on the phone), or null without location permission.
final readerAreaProvider =
    FutureProvider.autoDispose<({double lat, double lng})?>(
      (ref) => ref.watch(deviceAreaProvider).read(),
    );

typedef NearbyQuery = ({
  double lat,
  double lng,
  int radiusKm,
  ListingKind? kind,
});

final nearbyProvider = AsyncNotifierProvider.autoDispose
    .family<NearbyController, PagedList<NearbyPost>, NearbyQuery>(
      NearbyController.new,
    );

class NearbyController extends PagedListController<NearbyPost> {
  NearbyController(this.query);

  final NearbyQuery query;

  @override
  int get pageSize => nearbyPageSize;

  @override
  Future<List<NearbyPost>> fetchPage(NearbyPost? after) => ref
      .read(nearbyRepositoryProvider)
      .nearby(
        lat: query.lat,
        lng: query.lng,
        radiusKm: query.radiusKm,
        kind: query.kind,
        after: after,
      );
}

/// The Feed's Map pill: listings, site visits and rentals near the reader, within 1, 3 or 5 km.
class NearbyView extends ConsumerStatefulWidget {
  const NearbyView({super.key});

  @override
  ConsumerState<NearbyView> createState() => _NearbyViewState();
}

class _NearbyViewState extends ConsumerState<NearbyView> {
  int _radiusKm = 3;
  ListingKind? _kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final area = ref.watch(readerAreaProvider);
    return switch (area) {
      AsyncValue(hasValue: true, value: null) => ListView(
        padding: const EdgeInsets.all(Spacing.x6),
        children: [
          Icon(
            Icons.location_on_outlined,
            size: 48,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: Spacing.x3),
          Text(
            l10n.nearbyNeedsLocation,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.x4),
          FilledButton(
            onPressed: () async {
              if (await ref.read(deviceAreaProvider).askPermission()) ref.invalidate(readerAreaProvider);
            },
            child: Text(l10n.allowLocation),
          ),
        ],
      ),
      AsyncValue(value: final point?) => _list(context, (
        lat: point.lat,
        lng: point.lng,
        radiusKm: _radiusKm,
        kind: _kind,
      )),
      AsyncValue(:final error?) => ListView(
        padding: const EdgeInsets.all(Spacing.x6),
        children: [
          Text(
            friendlyErrorMessage(error, l10n),
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: () => ref.invalidate(readerAreaProvider),
            child: Text(l10n.tryAgain),
          ),
        ],
      ),
      _ => const SkeletonList(rows: 4),
    };
  }

  Widget _list(BuildContext context, NearbyQuery query) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final provider = nearbyProvider(query);
    final nearby = ref.watch(provider);
    final count = nearby.value?.items.length ?? 0;
    final header = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.x4,
          Spacing.x3,
          Spacing.x4,
          0,
        ),
        // Side by side where they fit; on a narrow phone (or in longer Hindi) the distance choices drop below.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Spacing.x2,
          runSpacing: Spacing.x2,
          children: [
            Text(
              l10n.nearbyCount(count, _radiusKm) +
                  (nearby.value?.hasMore ?? false ? '+' : ''),
              style: theme.textTheme.titleMedium,
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final km in const [1, 3, 5])
                  ButtonSegment(value: km, label: Text(l10n.nearbyRadius(km))),
              ],
              selected: {_radiusKm},
              onSelectionChanged: (selection) =>
                  setState(() => _radiusKm = selection.first),
            ),
          ],
        ),
      ),
      SizedBox(
        height: 56,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
          children: [
            for (final kind in [null, ...ListingKind.values])
              Padding(
                padding: const EdgeInsets.only(right: Spacing.x2),
                child: Center(
                  child: ChoiceChip(
                    // A kind's chip carries its pin colour: the map's key.
                    avatar: kind == null ? null : CircleAvatar(radius: 6, backgroundColor: listingKindColours[kind]),
                    label: Text(_kindLabel(l10n, kind)),
                    selected: _kind == kind,
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
                ),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x2),
        child: NearbyMap(centre: LatLng(query.lat, query.lng), items: nearby.value?.items ?? const [], radiusKm: _radiusKm),
      ),
    ];
    return RefreshIndicator(
      onRefresh: () =>
          ref.refresh(provider.future).then((_) {}, onError: (_) {}),
      child: switch (nearby) {
        AsyncValue(:final value?) => ListView.builder(
          padding: const EdgeInsets.only(bottom: 120),
          itemCount:
              header.length +
              (value.items.isEmpty ? 1 : value.items.length + 1),
          itemBuilder: (context, index) {
            if (index < header.length) return header[index];
            final i = index - header.length;
            if (value.items.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(Spacing.x6),
                child: Text(
                  l10n.nearbyEmpty,
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              );
            }
            if (i < value.items.length) return _NearbyTile(item: value.items[i]);
            return LoadMoreFooter(
              hasMore: value.hasMore,
              error: value.loadMoreError,
              onLoadMore: ref.read(provider.notifier).loadMore,
            );
          },
        ),
        AsyncValue(:final error?) => ListView(
          children: [
            ...header,
            Padding(
              padding: const EdgeInsets.all(Spacing.x6),
              child: Text(
                friendlyErrorMessage(error, l10n),
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(provider),
              child: Text(l10n.tryAgain),
            ),
          ],
        ),
        _ => ListView(children: [...header, const SkeletonList(rows: 4)]),
      },
    );
  }
}

String _kindLabel(AppLocalizations l10n, ListingKind? kind) => switch (kind) {
  null => l10n.all,
  ListingKind.listing => l10n.nearbyListings,
  ListingKind.visit => l10n.nearbyVisits,
  ListingKind.rental => l10n.nearbyRentals,
};

/// A nearby posting: kind, price, locality and distance on top, then the post itself.
class _NearbyTile extends StatelessWidget {
  const _NearbyTile({required this.item});

  final NearbyPost item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final price = item.pricePaise;
    final km = NumberFormat(
      '0.0',
      Localizations.localeOf(context).toLanguageTag(),
    ).format(item.distanceMetres / 1000);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3, Spacing.x4, 0),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.x4,
                Spacing.x3,
                Spacing.x4,
                0,
              ),
              child: Wrap(
                spacing: Spacing.x2,
                runSpacing: Spacing.x1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Chip(
                    label: Text(_kindLabel(l10n, item.kind)),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (price != null)
                    Text(
                      NumberFormat.compactSimpleCurrency(
                        locale: 'en_IN',
                        name: 'INR',
                      ).format(price / 100),
                      style: theme.textTheme.titleMedium,
                    ),
                  if (item.locality case final locality?)
                    Text(locality, style: theme.textTheme.bodySmall),
                  Text(l10n.distanceKm(km), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            PostCard(post: item.post, feedTag: null),
          ],
        ),
      ),
    );
  }
}
