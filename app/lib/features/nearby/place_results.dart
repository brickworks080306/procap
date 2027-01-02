import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import 'places_repository.dart';

/// The places found for [query], over the map while someone searches; tapping one gives it to [onChosen].
class PlaceResults extends ConsumerWidget {
  const PlaceResults({super.key, required this.query, required this.from, required this.onChosen});

  final String query;

  /// Where the map is: nearer places come first.
  final LatLng from;
  final ValueChanged<FoundPlace> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final search = placeResultsProvider((query: query, from: from));
    // In a browser, touches would otherwise reach the map underneath too, and stop its move to the chosen place.
    return PointerInterceptor(
      child: Material(
        color: theme.colorScheme.surface,
        child: switch (ref.watch(search)) {
          AsyncValue(:final error?) => ListView(
            padding: const EdgeInsets.all(Spacing.x6),
            children: [
              Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
              TextButton(onPressed: () => ref.invalidate(search), child: Text(l10n.tryAgain)),
            ],
          ),
          AsyncValue(:final value?) => ListView(
            children: [
              if (value.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Spacing.x6),
                  child: Text(l10n.placeNotFound, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                ),
              for (final place in value)
                ListTile(
                  minTileHeight: 56,
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(place.name),
                  subtitle: place.near == null ? null : Text(place.near!),
                  onTap: () => onChosen(place),
                ),
              // OpenStreetMap's licence asks for this credit.
              Padding(
                padding: const EdgeInsets.all(Spacing.x4),
                child: Text(l10n.placesCredit, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
              ),
            ],
          ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}
