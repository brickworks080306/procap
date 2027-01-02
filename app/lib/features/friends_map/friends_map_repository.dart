import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_service.dart';
import '../consent/consent_kind.dart';
import '../consent/consent_repository.dart';

final friendsMapRepositoryProvider = Provider<FriendsMapRepository>((ref) => FriendsMapRepository(Supabase.instance.client));

/// A friend on the map, at their approximate area (about a kilometre wide).
class MapFriend {
  const MapFriend({required this.id, required this.fullName, this.photoPath, required this.lat, required this.lng, required this.seenAt});

  final String id;
  final String fullName;
  final String? photoPath;
  final double lat;
  final double lng;
  final DateTime seenAt;
}

class FriendsMapRepository {
  FriendsMapRepository(this._client);

  final SupabaseClient _client;

  /// Saves where the reader is; the server rounds it to about a kilometre and refuses without the location consent.
  Future<void> setMyArea(double lat, double lng) => _client.rpc<void>('set_my_area', params: {'lat': lat, 'lng': lng});

  Future<List<MapFriend>> friendsOnMap() async {
    final rows = await _client.rpc<List<dynamic>>('friends_on_map');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        MapFriend(
          id: row['person_id'] as String,
          fullName: row['full_name'] as String,
          photoPath: row['avatar_path'] as String?,
          lat: (row['lat'] as num).toDouble(),
          lng: (row['lng'] as num).toDouble(),
          seenAt: DateTime.parse(row['updated_at'] as String),
        ),
    ];
  }

  /// The friends the reader hides their area from.
  Future<Set<String>> hiddenFrom() async => (await _client.rpc<List<dynamic>>('my_map_hidden_from')).cast<String>().toSet();

  Future<void> hideFrom(String personId, {required bool hide}) =>
      _client.rpc<void>('hide_on_map_from', params: {'person': personId, 'hide': hide});
}

final deviceAreaProvider = Provider<DeviceArea>((ref) => const DeviceArea());

/// The phone's approximate position. Low accuracy is enough: the server keeps only a kilometre-wide area.
class DeviceArea {
  const DeviceArea();

  /// The browser demo (built with DEMO_BUILD=true) is shown wherever the viewer is, but its people and listings are
  /// in Jaipur, so its maps stand in Malviya Nagar instead of asking for the viewer's position.
  static const _demo = bool.fromEnvironment('DEMO_BUILD');
  static const _demoArea = (lat: 26.85, lng: 75.81);

  Future<bool> hasPermission() async {
    if (_demo) return true;
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse || permission == LocationPermission.always;
  }

  /// Shows the phone's own permission question (only from the friends map, where the reason is on screen).
  Future<bool> askPermission() async {
    if (_demo) return true;
    final permission = await Geolocator.requestPermission();
    return permission == LocationPermission.whileInUse || permission == LocationPermission.always;
  }

  /// Where the phone is, or null without permission.
  Future<({double lat, double lng})?> read() async {
    if (_demo) return _demoArea;
    if (!await hasPermission()) return null;
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)),
    );
    // Rounded here too (the server rounds again), so the exact point never leaves the phone.
    double toArea(double degrees) => (degrees * 100).roundToDouble() / 100;
    return (lat: toArea(position.latitude), lng: toArea(position.longitude));
  }
}

/// On app open: shares the person's area if they allowed the friends map and the phone already has permission.
/// Never asks for permission here.
Future<void> reportAreaOnOpen(Ref ref) async {
  final choices = await ref.read(consentRepositoryProvider).currentChoices();
  if (choices[ConsentKind.location] != true) return;
  final area = await ref.read(deviceAreaProvider).read();
  if (area == null) return;
  await ref.read(friendsMapRepositoryProvider).setMyArea(area.lat, area.lng);
}

/// Runs [reportAreaOnOpen] once per app start, and again when a different person signs in. Reporting is best effort:
/// offline, location off or slow to fix, the map keeps the last area for 7 days and the next open tries again, so a
/// failure is not shown to the person.
final areaReportProvider = FutureProvider<void>((ref) async {
  ref.watch(authChangesProvider);
  if (ref.watch(authServiceProvider).currentUserId == null) return;
  try {
    await reportAreaOnOpen(ref);
  } on Exception {
    // See above: nothing for the person to do.
  }
});
