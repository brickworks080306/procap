import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../friends_map/friends_map_repository.dart';
import '../friends_map/friends_map_screen.dart';
import '../profile/city.dart';
import '../profile/profile_providers.dart';

/// A place someone adds to their post: a point on the map, and the area's name if they typed one.
typedef PostPlace = ({double lat, double lng, String? name});

/// The same limit as the database.
const _maxAreaNameLength = 80;

const _cityCentres = {
  City.jaipur: jaipurCentre,
  City.jodhpur: LatLng(26.27, 73.01),
  City.udaipur: LatLng(24.58, 73.69),
  City.kota: LatLng(25.16, 75.84),
  City.ajmer: LatLng(26.47, 74.63),
  City.bhiwadi: LatLng(28.20, 76.85),
};

/// Where the map opens: near the person if the phone already allows it, otherwise their city. Never asks here.
final _startProvider = FutureProvider.autoDispose<LatLng>((ref) async {
  final device = ref.watch(deviceAreaProvider);
  final profile = ref.watch(myProfileProvider.future);
  try {
    if (await device.read() case final area?) return LatLng(area.lat, area.lng);
  } on Exception {
    // Location is off or slow: the city will do.
  }
  return _cityCentres[(await profile)?.city] ?? jaipurCentre;
});

/// Choose a place for a post, as in WhatsApp: move the map under the pin, name the area if you like, and add it.
/// Returns a [PostPlace], or null when closed.
class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({super.key});

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  final _name = TextEditingController();
  MapLibreMapController? _map;

  /// Why "Go to my area" did not work, on the page itself: a snack bar would cover the main button.
  String? _areaProblem;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _goToMyArea() async {
    final l10n = AppLocalizations.of(context);
    final device = ref.read(deviceAreaProvider);
    String? problem;
    try {
      final area = await device.askPermission() ? await device.read() : null;
      if (area == null) {
        problem = l10n.placeNeedsLocation;
      } else {
        await _map?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(area.lat, area.lng), 14));
      }
    } catch (error) {
      problem = friendlyErrorMessage(error, l10n);
    }
    if (mounted) setState(() => _areaProblem = problem);
  }

  Future<void> _add(LatLng start) async {
    final region = await _map?.getVisibleRegion();
    if (!mounted) return;
    final centre = region == null
        ? start
        : LatLng(
            (region.northeast.latitude + region.southwest.latitude) / 2,
            (region.northeast.longitude + region.southwest.longitude) / 2,
          );
    // To about 110 m, as the database keeps it, so a post never pins a home exactly.
    double rounded(double degrees) => (degrees * 1000).roundToDouble() / 1000;
    final name = _name.text.trim();
    final PostPlace place = (lat: rounded(centre.latitude), lng: rounded(centre.longitude), name: name.isEmpty ? null : name);
    Navigator.of(context).pop(place);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final start = ref.watch(_startProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addLocation)),
      body: start == null
          ? const SkeletonList()
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ref.watch(mapViewProvider)(
                        initialCamera: CameraPosition(target: start, zoom: 14),
                        onMapCreated: (controller) => _map = controller,
                        onStyleLoaded: () {},
                      ),
                      // The pin's tip, not its middle, marks the place.
                      const IgnorePointer(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 48),
                          child: Icon(Icons.location_on, size: 48, color: procapCoral),
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.x4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: Spacing.x3,
                      children: [
                        Text(l10n.placeHint, style: theme.textTheme.bodyMedium),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                          onPressed: _goToMyArea,
                          icon: const Icon(Icons.my_location),
                          label: Text(l10n.goToMyArea),
                        ),
                        if (_areaProblem case final problem?)
                          Text(problem, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                        TextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: [CodePointLimitFormatter(_maxAreaNameLength)],
                          decoration: InputDecoration(labelText: l10n.placeName, hintText: l10n.placeNameExample),
                        ),
                        FilledButton.icon(
                          onPressed: () => _add(start),
                          icon: const Icon(Icons.check),
                          label: Text(l10n.useThisPlace),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
