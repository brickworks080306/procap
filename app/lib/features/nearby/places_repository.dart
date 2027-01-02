import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final placesRepositoryProvider = Provider<PlacesRepository>((ref) => PlacesRepository(Supabase.instance.client));

/// The places found for what was typed, looking from a point on the map.
final placeResultsProvider = FutureProvider.autoDispose.family<List<FoundPlace>, ({String query, LatLng from})>(
  (ref, search) => ref.watch(placesRepositoryProvider).search(search.query, from: search.from),
);

/// The server matches from this many characters up.
const placeSearchMinLength = 2;

/// A real place found by its name.
class FoundPlace {
  const FoundPlace({required this.name, this.near, required this.position});

  final String name;

  /// The city or town it belongs to, to tell places with the same name apart.
  final String? near;
  final LatLng position;

  static final _spacesAndMarks = RegExp(r'[\s\p{P}]', unicode: true);
  static final _hindi = RegExp('[\u0900-\u097f]');

  /// Whether [typed] is this place's name or the start of it, not only a similar spelling. Hindi letters are never
  /// matched by similar spelling, so a place found with them is the one typed.
  bool isNamed(String typed) {
    String plain(String text) => text.toLowerCase().replaceAll(_spacesAndMarks, '');
    return _hindi.hasMatch(typed) || plain(name).startsWith(plain(typed));
  }
}

/// Place names, from ProCap's own copy of OpenStreetMap's list.
class PlacesRepository {
  PlacesRepository(this._client);

  final SupabaseClient _client;

  /// The eight best matches, nearest to [from] first.
  Future<List<FoundPlace>> search(String query, {required LatLng from}) async {
    final rows = await _client.rpc<List<dynamic>>(
      'search_places',
      params: {'query': query, 'from_lat': from.latitude, 'from_lng': from.longitude},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        FoundPlace(
          name: row['name'] as String,
          near: row['near'] as String?,
          position: LatLng((row['lat'] as num).toDouble(), (row['lng'] as num).toDouble()),
        ),
    ];
  }

  /// The name of the area at a point, or null where none is known.
  Future<String?> areaNameAt(LatLng point) =>
      _client.rpc<String?>('area_name_at', params: {'at_lat': point.latitude, 'at_lng': point.longitude});
}
