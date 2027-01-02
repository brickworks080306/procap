import 'dart:async';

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
import 'place_results.dart';
import 'places_repository.dart';

/// A place someone adds to their post: a point on the map, and the area's name if it has one.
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

/// Choose a place for a post, as in WhatsApp: search for it or move the map under the pin, and add it. The area's name
/// fills in by itself. Typing a name there instead moves the pin to that place, if it is a known one.
/// Returns a [PostPlace], or null when closed.
class PlacePickerScreen extends ConsumerStatefulWidget {
  const PlacePickerScreen({super.key});

  @override
  ConsumerState<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends ConsumerState<PlacePickerScreen> {
  final _name = TextEditingController();
  final _searchBox = TextEditingController();
  Timer? _pause;
  MapLibreMapController? _map;

  /// What is searched: the box's text once typing pauses, and where the map was then. Null shows the map.
  ({String query, LatLng from})? _search;

  /// The place chosen from the search, until the map is moved away from it.
  FoundPlace? _chosen;

  /// They typed the area's name themselves, so moving the map must not replace it.
  bool _namedByHand = false;

  /// Runs once they pause typing the area's name.
  Timer? _namePause;

  /// Why "Go to my area" did not work, on the page itself: a snack bar would cover the main button.
  String? _areaProblem;

  @override
  void dispose() {
    _pause?.cancel();
    _namePause?.cancel();
    _searchBox.dispose();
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

  /// The point under the pin.
  Future<LatLng> _centre(LatLng start) async {
    final region = await _map?.getVisibleRegion();
    if (region == null) return _chosen?.position ?? start;
    return LatLng(
      (region.northeast.latitude + region.southwest.latitude) / 2,
      (region.northeast.longitude + region.southwest.longitude) / 2,
    );
  }

  void _typed(String text, LatLng start) {
    _pause?.cancel();
    final query = text.trim();
    // Show or hide the clear button, and go back to the map, straight away.
    setState(() {
      if (query.length < placeSearchMinLength) _search = null;
    });
    if (query.length < placeSearchMinLength) return;
    _pause = Timer(const Duration(milliseconds: 350), () async {
      final from = await _centre(start);
      // Ignored if they typed on, or chose a place, meanwhile.
      if (mounted && _searchBox.text.trim() == query) setState(() => _search = (query: query, from: from));
    });
  }

  void _closeSearch() {
    _pause?.cancel();
    _searchBox.clear();
    FocusScope.of(context).unfocus();
    setState(() => _search = null);
  }

  Future<void> _choose(FoundPlace place) async {
    _closeSearch();
    _chosen = place;
    _namePause?.cancel();
    _namedByHand = false;
    _name.text = place.name;
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(place.position, 15));
  }

  /// Once the map rests, names the area under the pin, unless the place was searched for or named by hand.
  Future<void> _nameArea(LatLng start) async {
    final centre = await _centre(start);
    if (!mounted || _namedByHand) return;
    if (_chosen case final chosen? when _isSamePlace(chosen.position, centre)) return;
    _chosen = null;
    String? name;
    try {
      name = await ref.read(placesRepositoryProvider).areaNameAt(centre);
    } on Exception {
      // The name is optional: they can type it.
    }
    // The map may have moved on, or a name been typed, while the server answered.
    if (!mounted || _namedByHand || _chosen != null || !_isSamePlace(centre, await _centre(start))) return;
    _name.text = name ?? '';
  }

  /// Within about 100 m, as exact as a post's place is kept.
  bool _isSamePlace(LatLng a, LatLng b) => _isWithin(0.001, a, b);

  bool _isWithin(double degrees, LatLng a, LatLng b) =>
      (a.latitude - b.latitude).abs() < degrees && (a.longitude - b.longitude).abs() < degrees;

  void _nameTyped(String text, LatLng start) {
    _namedByHand = text.trim().isNotEmpty;
    _namePause?.cancel();
    _namePause = Timer(const Duration(milliseconds: 600), () => _goToNamedArea(start));
  }

  /// Moves the pin to the area whose name was typed. A name of their own, such as a new project's, moves nothing.
  Future<void> _goToNamedArea(LatLng start) async {
    final typed = _name.text.trim();
    if (typed.length < 3) return;
    final from = await _centre(start);
    FoundPlace? place;
    try {
      place = (await ref.read(placesRepositoryProvider).search(typed, from: from)).firstOrNull;
    } on Exception {
      return; // They can still move the map themselves.
    }
    // Ignored if they typed on meanwhile.
    if (!mounted || place == null || _name.text.trim() != typed || !place.isNamed(typed)) return;
    // Already there, about a kilometre around: a pin put exactly on a plot stays on it.
    if (_isWithin(0.01, place.position, from)) return;
    _chosen = place;
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(place.position, 15));
  }

  Future<void> _add(LatLng start) async {
    // Tapped straight after typing a name: the pin goes there first, so the name and the point agree.
    if (_namePause?.isActive ?? false) {
      _namePause!.cancel();
      await _goToNamedArea(start);
    }
    final centre = await _centre(start);
    if (!mounted) return;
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
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchBox,
          enabled: start != null,
          textInputAction: TextInputAction.search,
          onChanged: start == null ? null : (text) => _typed(text, start),
          decoration: InputDecoration(
            hintText: l10n.searchPlace,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchBox.text.isEmpty
                ? null
                : IconButton(tooltip: l10n.clearSearch, icon: const Icon(Icons.close), onPressed: _closeSearch),
            contentPadding: const EdgeInsets.symmetric(vertical: Spacing.x2),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(99)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(99),
              borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
        ),
        actions: const [SizedBox(width: Spacing.x4)],
      ),
      body: start == null
          ? const SkeletonList()
          : Stack(
              children: [
                _mapAndName(start),
                // Over the map, which stays as it was.
                if (_search case final search?)
                  Positioned.fill(
                    child: PlaceResults(query: search.query, from: search.from, onChosen: _choose),
                  ),
              ],
            ),
    );
  }

  Widget _mapAndName(LatLng start) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              ref.watch(mapViewProvider)(
                initialCamera: CameraPosition(target: start, zoom: 14),
                onMapCreated: (controller) => _map = controller,
                onStyleLoaded: () => _nameArea(start),
                onCameraIdle: () => _nameArea(start),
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
                  onChanged: (text) => _nameTyped(text, start),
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
    );
  }
}
