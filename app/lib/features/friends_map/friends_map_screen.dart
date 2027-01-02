import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../consent/consent_kind.dart';
import '../consent/consent_repository.dart';
import '../feed/post_card.dart';
import '../profile/profile_photo.dart';
import 'friends_map_repository.dart';

/// Free map tiles from OpenFreeMap: no account or key (default chosen for Task 10.1; swap here for another provider).
const mapStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

/// Jaipur, where the map opens before anyone is on it.
const jaipurCentre = LatLng(26.91, 75.79);

final _locationAllowedProvider = FutureProvider.autoDispose<bool>(
    (ref) async => (await ref.watch(consentRepositoryProvider).currentChoices())[ConsentKind.location] == true);

final _permissionProvider = FutureProvider.autoDispose<bool>((ref) => ref.watch(deviceAreaProvider).hasPermission());

/// The native map. Widget tests replace it with a plain box, because native views cannot run there.
final mapViewProvider = Provider<
    Widget Function({
      required CameraPosition initialCamera,
      required void Function(MapLibreMapController) onMapCreated,
      required VoidCallback onStyleLoaded,
      void Function(LatLng)? onTap,
      VoidCallback? onCameraIdle,
    })>(
  (ref) => ({required initialCamera, required onMapCreated, required onStyleLoaded, onTap, onCameraIdle}) => MapLibreMap(
        styleString: mapStyleUrl,
        initialCameraPosition: initialCamera,
        onMapCreated: onMapCreated,
        onStyleLoadedCallback: onStyleLoaded,
        onCameraIdle: onCameraIdle,
        // A tap on a dot counts too, not only on the map around it.
        featureTapsTriggersMapClick: true,
        onMapClick: onTap == null ? null : (_, place) => onTap(place),
      ),
);

final friendsOnMapProvider = FutureProvider.autoDispose<List<MapFriend>>((ref) => ref.watch(friendsMapRepositoryProvider).friendsOnMap());

/// The friends map: friends (people who follow each other) who share their area, on a map and in a list, like Snapchat's map but by area only.
class FriendsMapScreen extends ConsumerStatefulWidget {
  const FriendsMapScreen({super.key});

  @override
  ConsumerState<FriendsMapScreen> createState() => _FriendsMapScreenState();
}

class _FriendsMapScreenState extends ConsumerState<FriendsMapScreen> {
  MapLibreMapController? _map;
  bool _busy = false;

  /// Turns the location consent on (when off), asks the phone for permission, and shares the area.
  Future<void> _share({required bool recordConsent}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      if (recordConsent) await ref.read(consentRepositoryProvider).record({ConsentKind.location: true});
      final device = ref.read(deviceAreaProvider);
      if (await device.hasPermission() || await device.askPermission()) {
        final area = await device.read();
        if (area != null) await ref.read(friendsMapRepositoryProvider).setMyArea(area.lat, area.lng);
      }
      ref.invalidate(_locationAllowedProvider);
      ref.invalidate(_permissionProvider);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _drawFriends(List<MapFriend> friends) async {
    final map = _map;
    if (map == null) return;
    final primary = Theme.of(context).colorScheme.primary;
    final color = '#${primary.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    await map.clearCircles();
    await map.addCircles([
      for (final friend in friends)
        CircleOptions(
          geometry: LatLng(friend.lat, friend.lng),
          circleRadius: 12,
          circleColor: color,
          circleOpacity: 0.6,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allowed = ref.watch(_locationAllowedProvider).value;
    final permitted = ref.watch(_permissionProvider).value;
    final friends = ref.watch(friendsOnMapProvider);
    ref.listen(friendsOnMapProvider, (_, next) {
      if (next.value case final value?) _drawFriends(value);
    });
    final first = friends.value?.firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.friendsMap)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(friendsOnMapProvider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          children: [
            if (allowed == false || permitted == false)
              Padding(
                padding: const EdgeInsets.all(Spacing.x4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.friendsMapHint),
                    const SizedBox(height: Spacing.x3),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _share(recordConsent: allowed == false),
                      icon: _busy ? const ButtonSpinner() : const Icon(Icons.location_on_outlined),
                      label: Text(allowed == false ? l10n.consentLocationTitle : l10n.allowLocation),
                    ),
                  ],
                ),
              ),
            SizedBox(
              height: 320,
              child: ref.watch(mapViewProvider)(
                initialCamera: CameraPosition(target: first == null ? jaipurCentre : LatLng(first.lat, first.lng), zoom: 11),
                onMapCreated: (controller) => _map = controller,
                onStyleLoaded: () => _drawFriends(friends.value ?? const []),
              ),
            ),
            ...switch (friends) {
              AsyncValue(:final value?) when value.isEmpty => [
                  Padding(padding: const EdgeInsets.all(Spacing.x4), child: Text(l10n.noFriendsOnMap)),
                ],
              AsyncValue(:final value?) => [
                  for (final friend in value)
                    ListTile(
                      leading: ProfileAvatar(photoPath: friend.photoPath, radius: 20),
                      title: Text(friend.fullName),
                      subtitle: Text(postTimeLabel(friend.seenAt, DateTime.now(), l10n, Localizations.localeOf(context).toString())),
                      onTap: () => _map?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(friend.lat, friend.lng), 13)),
                    ),
                ],
              AsyncValue(:final error?) => [
                  TextButton(
                    onPressed: () => ref.invalidate(friendsOnMapProvider),
                    child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
                  ),
                ],
              _ => [const SkeletonList()],
            },
            if (allowed == true)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => context.push('/profile/friends-map/hidden'),
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: Text(l10n.hideMyArea),
                ),
              ),
            const SizedBox(height: Spacing.x8),
          ],
        ),
      ),
    );
  }
}
