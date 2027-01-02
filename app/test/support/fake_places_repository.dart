import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:procap/features/nearby/places_repository.dart';

/// Place names in memory, for tests.
class FakePlacesRepository implements PlacesRepository {
  FakePlacesRepository({this.found = const [], this.areaName, this.error});

  final List<FoundPlace> found;
  String? areaName;
  Exception? error;
  final List<String> searches = [];

  @override
  Future<List<FoundPlace>> search(String query, {required LatLng from}) async {
    searches.add(query);
    if (error case final error?) throw error;
    return found;
  }

  @override
  Future<String?> areaNameAt(LatLng point) async {
    if (error case final error?) throw error;
    return areaName;
  }
}

/// Stands in for the native map, which cannot run in widget tests; [onCameraIdle] is called when a test rests the map.
class MapStandIn extends StatelessWidget {
  const MapStandIn({super.key, this.onCameraIdle});

  final VoidCallback? onCameraIdle;

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
