import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/theme/app_theme.dart';
import '../friends_map/friends_map_screen.dart';
import 'nearby_overview.dart';
import 'nearby_repository.dart';

/// Each kind of posting's pin colour, also shown on its filter chip as the map's key.
const listingKindColours = {ListingKind.listing: procapAmber, ListingKind.visit: procapCoral, ListingKind.rental: procapMint};

/// The pin colour of an ordinary post with a place.
const placeColour = procapViolet;

/// The height of the map on the page.
const _mapHeight = 240.0;

/// How far from a pin's middle a tap still counts: a 48 dp target.
const _tapRadius = 24.0;

/// The postings whose pins are under a tap at [place], closest first. [degreesPerPixel] is how much latitude one
/// pixel of the map covers.
List<NearbyPost> postsUnderTap(LatLng place, List<NearbyPost> items, {required double degreesPerPixel}) {
  double distance(NearbyPost item) {
    final up = item.lat! - place.latitude;
    final across = (item.lng! - place.longitude) * cos(place.latitude * pi / 180);
    return sqrt(up * up + across * across) / degreesPerPixel;
  }

  return [
    for (final item in items)
      if (item.lat != null && item.lng != null && distance(item) <= _tapRadius) item,
  ]..sort((a, b) => distance(a).compareTo(distance(b)));
}

/// The Map pill's map: the reader's area as a navy dot and a pin for each posting nearby, in its kind's colour.
/// Tapping a pin shows a small overview of what is there. The map zooms to the chosen distance.
class NearbyMap extends ConsumerStatefulWidget {
  const NearbyMap({super.key, required this.centre, required this.items, required this.radiusKm});

  final LatLng centre;
  final List<NearbyPost> items;
  final int radiusKm;

  @override
  ConsumerState<NearbyMap> createState() => _NearbyMapState();
}

class _NearbyMapState extends ConsumerState<NearbyMap> {
  MapLibreMapController? _map;
  bool _styleLoaded = false;

  double get _zoom => switch (widget.radiusKm) { 1 => 14.2, 3 => 12.8, _ => 12.0 };

  @override
  void didUpdateWidget(NearbyMap old) {
    super.didUpdateWidget(old);
    if (old.radiusKm != widget.radiusKm || old.centre != widget.centre) {
      _map?.animateCamera(CameraUpdate.newLatLngZoom(widget.centre, _zoom));
    }
    if (old.items != widget.items) _drawPins();
  }

  Future<void> _drawPins() async {
    final map = _map;
    if (map == null || !_styleLoaded) return;
    String hex(Color colour) => '#${colour.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
    await map.clearCircles();
    await map.addCircles([
      CircleOptions(geometry: widget.centre, circleRadius: 8, circleColor: hex(procapNavy), circleStrokeWidth: 3, circleStrokeColor: '#ffffff'),
      for (final item in widget.items)
        if (item case NearbyPost(:final lat?, :final lng?))
          CircleOptions(
            geometry: LatLng(lat, lng),
            circleRadius: 9,
            circleColor: hex(listingKindColours[item.kind] ?? placeColour),
            circleStrokeWidth: 3,
            circleStrokeColor: '#ffffff',
          ),
    ]);
  }

  Future<void> _openPin(LatLng place) async {
    final region = await _map?.getVisibleRegion();
    if (region == null || !mounted) return;
    final degreesPerPixel = (region.northeast.latitude - region.southwest.latitude) / _mapHeight;
    final posts = postsUnderTap(place, widget.items, degreesPerPixel: degreesPerPixel);
    if (posts.isNotEmpty) await showNearbyOverview(context, posts);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(Radii.card),
          child: SizedBox(
            height: _mapHeight,
            child: ref.watch(mapViewProvider)(
              initialCamera: CameraPosition(target: widget.centre, zoom: _zoom),
              onMapCreated: (controller) => _map = controller,
              onStyleLoaded: () {
                _styleLoaded = true;
                _drawPins();
              },
              onTap: _openPin,
            ),
          ),
        ),
      );
}
