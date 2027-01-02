import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../feed/post.dart';

/// What a nearby posting is (the same list as the database).
enum ListingKind { listing, visit, rental }

/// A post with a place near the reader: the post, how far it is, and its listing details, if it is a listing.
class NearbyPost {
  const NearbyPost({
    required this.post,
    required this.distanceMetres,
    this.kind,
    this.pricePaise,
    this.locality,
    this.lat,
    this.lng,
  });

  final Post post;
  final double distanceMetres;

  /// Null for an ordinary post with a place.
  final ListingKind? kind;

  /// Money is whole paise (database rule).
  final int? pricePaise;
  final String? locality;

  /// Where the posting is, for its pin on the map.
  final double? lat;
  final double? lng;
}

/// How many nearby postings load at a time (the same as nearby_posts()).
const nearbyPageSize = 20;

final nearbyRepositoryProvider = Provider<NearbyRepository>(
  (ref) => NearbyRepository(Supabase.instance.client),
);

class NearbyRepository {
  NearbyRepository(this._client);

  final SupabaseClient _client;

  /// Posts with a place within [radiusKm] of the point, nearest first, after [after]. [kind] null means all kinds.
  Future<List<NearbyPost>> nearby({
    required double lat,
    required double lng,
    required int radiusKm,
    ListingKind? kind,
    NearbyPost? after,
  }) async {
    final ranked = await _client.rpc<List<dynamic>>(
      'nearby_posts',
      params: {
        'from_lat': lat,
        'from_lng': lng,
        'radius_km': radiusKm,
        'kind': kind?.name,
        if (after != null) 'after_distance_m': after.distanceMetres,
        if (after != null) 'after_id': after.post.id,
      },
    );
    if (ranked.isEmpty) return const [];
    final distances = <String, double>{
      for (final row in ranked.cast<Map<String, dynamic>>())
        row['post_id'] as String: (row['distance_m'] as num).toDouble(),
    };
    final photoUrl = _client.storage.from('post-photos').getPublicUrl;
    final rows = await _client
        .from('posts')
        .select('${Post.columns}, listing_kind, price_paise, locality, lat, lng')
        .inFilter('id', distances.keys.toList());
    final byId = {for (final row in rows) row['id'] as String: row};
    return [
      for (final MapEntry(key: id, value: distance) in distances.entries)
        if (byId[id] case final row?)
          NearbyPost(
            post: Post.fromRow(row, photoUrl: photoUrl),
            distanceMetres: distance,
            kind: ListingKind.values.asNameMap()[row['listing_kind']],
            pricePaise: row['price_paise'] as int?,
            locality: row['locality'] as String?,
            lat: (row['lat'] as num?)?.toDouble(),
            lng: (row['lng'] as num?)?.toDouble(),
          ),
    ];
  }
}
