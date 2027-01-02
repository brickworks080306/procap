import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:procap/features/nearby/nearby_map.dart';
import 'package:procap/features/nearby/nearby_overview.dart';
import 'package:procap/features/nearby/nearby_repository.dart';
import 'package:procap/features/nearby/places_repository.dart';

import '../../support/fake_feed_repository.dart';
import '../../support/fake_friends_map.dart';
import '../../support/fake_places_repository.dart';
import '../../support/pump_app.dart';

/// A place on a post: added while writing it, and opened from its dot on the Map.
void main() {
  NearbyPost at(String id, double? lat, double? lng, {ListingKind? kind, int? pricePaise, String? locality}) => NearbyPost(
        post: samplePost(id: id, body: 'About $id'),
        distanceMetres: 800,
        kind: kind,
        pricePaise: pricePaise,
        locality: locality,
        lat: lat,
        lng: lng,
      );

  group('postsUnderTap', () {
    const tap = LatLng(26.9, 75.8);
    List<String> under(List<NearbyPost> items) =>
        [for (final item in postsUnderTap(tap, items, degreesPerPixel: 0.0001)) item.post.id];

    test('finds the dots within 24 pixels of the tap, closest first', () {
      expect(under([at('near', 26.902, 75.8), at('far', 26.903, 75.8), at('exact', 26.9, 75.8)]), ['exact', 'near']);
    });

    test('a step east is shorter than the same step north, as on the map', () {
      expect(under([at('east', 26.9, 75.8026), at('north', 26.9026, 75.8)]), ['east']);
    });

    test('skips posts without a place', () => expect(under([at('none', null, null)]), isEmpty));
  });

  testWidgets('a dot shows a small overview of each post there, and See post opens the whole post', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester);
    final context = tester.element(find.byType(Scaffold).first);
    showNearbyOverview(context, [
      at('flat', 26.9, 75.8, kind: ListingKind.visit, pricePaise: 550000000, locality: 'Malviya Nagar'),
      at('thought', 26.9, 75.8),
    ]).ignore();
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    Finder inSheet(String text) => find.descendant(of: sheet, matching: find.text(text));
    expect(inSheet('Site visit'), findsOneWidget, reason: 'an ordinary post has no kind');
    expect(inSheet('Malviya Nagar'), findsOneWidget);
    expect(inSheet('0.8 km away'), findsNWidgets(2));
    expect(inSheet('About flat'), findsOneWidget);
    expect(inSheet('About thought'), findsOneWidget);

    await tester.tap(find.text('See post').last);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.widgetWithText(AppBar, 'Post'), findsOneWidget);
    expect(find.text('About thought'), findsOneWidget);
  });

  group('writing a post', () {
    Future<FakeFeedRepository> openPicker(WidgetTester tester, FakeDeviceArea area, {FakePlacesRepository? places}) async {
      usePhoneScreen(tester);
      final feeds = FakeFeedRepository();
      await pumpProCapApp(tester, feeds: feeds, deviceArea: area, places: places);
      await openFeed(tester);
      await openComposer(tester);
      await tester.enterText(find.byType(TextField).first, 'Site visit on Sunday');
      await tester.tap(find.text('Add location'));
      await tester.pumpAndSettle();
      return feeds;
    }

    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('the chosen place is sent with the post, to about 100 metres', (tester) async {
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true));
      await tester.enterText(find.widgetWithText(TextField, 'Area name (optional)'), '  Raja Park ');
      await tapVisible(tester, find.text('Use this place'));
      expect(find.text('Raja Park'), findsOneWidget);

      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [(lat: 26.912, lng: 75.787, name: 'Raja Park')]);
      expect(feeds.createdKinds, [null], reason: 'the kind is optional');
    });

    const jagatpura = FoundPlace(name: 'Jagatpura', near: 'Jaipur', position: LatLng(26.83, 75.86));
    final nameBox = find.widgetWithText(TextField, 'Area name (optional)');

    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.widgetWithText(TextField, 'Search a place'), text);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    Future<void> restMap(WidgetTester tester) async {
      tester.widget<MapStandIn>(find.byType(MapStandIn)).onCameraIdle!();
      await tester.pumpAndSettle();
    }

    String areaName(WidgetTester tester) => tester.widget<TextField>(nameBox).controller!.text;

    testWidgets('a place found by name is sent with its real position and name', (tester) async {
      final places = FakePlacesRepository(found: [jagatpura], areaName: 'Another colony');
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true), places: places);
      await search(tester, 'jagat');
      expect(places.searches, ['jagat'], reason: 'asked once typing pauses');
      expect(find.text('Jaipur'), findsOneWidget, reason: 'which Jagatpura it is');
      expect(find.text('Place names from OpenStreetMap'), findsOneWidget);

      await tapVisible(tester, find.text('Jagatpura'));
      await restMap(tester);
      expect(areaName(tester), 'Jagatpura', reason: 'the chosen name stays once the map gets there');

      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [(lat: 26.83, lng: 75.86, name: 'Jagatpura')]);
    });

    testWidgets('the area under the pin is named by itself, but never over a name typed by hand', (tester) async {
      final places = FakePlacesRepository(areaName: 'Bani Park');
      await openPicker(tester, FakeDeviceArea(permitted: true), places: places);
      await restMap(tester);
      expect(areaName(tester), 'Bani Park');

      places.areaName = null;
      await restMap(tester);
      expect(areaName(tester), '', reason: 'the old name does not stay on a place without one');

      places.areaName = 'Sodala';
      await tester.enterText(nameBox, 'Green Villas');
      await restMap(tester);
      expect(areaName(tester), 'Green Villas');
    });

    testWidgets('typing the name of a known area moves the pin there, without tapping anything', (tester) async {
      const sindhiCamp = FoundPlace(name: 'Sindhi Camp', near: 'Jaipur', position: LatLng(26.924, 75.801));
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true), places: FakePlacesRepository(found: [sindhiCamp], areaName: 'Bani Park'));
      await tester.enterText(nameBox, 'sindhi camp');
      await tester.pump(const Duration(milliseconds: 700));
      await restMap(tester);
      expect(areaName(tester), 'sindhi camp', reason: 'what they typed stays');

      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [(lat: 26.924, lng: 75.801, name: 'sindhi camp')]);
    });

    testWidgets('the pin goes to the typed area even when the place is used straight away', (tester) async {
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true), places: FakePlacesRepository(found: [jagatpura]));
      await tester.enterText(nameBox, 'Jagatpura');
      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [(lat: 26.83, lng: 75.86, name: 'Jagatpura')]);
    });

    testWidgets('a name of their own that only looks like a known area leaves the pin alone', (tester) async {
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true), places: FakePlacesRepository(found: [jagatpura]));
      await tester.enterText(nameBox, 'Jagat Villas');
      await tester.pump(const Duration(milliseconds: 700));
      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [(lat: 26.912, lng: 75.787, name: 'Jagat Villas')]);
    });

    testWidgets('finding nothing, or being offline, still lets them add the place', (tester) async {
      final places = FakePlacesRepository();
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true), places: places);
      await search(tester, 'xyz');
      expect(find.textContaining('No place found with this name'), findsOneWidget);

      places.error = Exception('offline');
      await search(tester, 'xyza');
      expect(find.text('Try again'), findsOneWidget);

      await tapVisible(tester, find.byTooltip('Clear'));
      await restMap(tester);
      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces.single?.name, isNull);
    });

    testWidgets('a post with a place can be a listing, a site visit or a rental', (tester) async {
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true));
      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.text('Rental'));
      await tapVisible(tester, find.text('Site visit'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdKinds, [ListingKind.visit]);
    });

    testWidgets('a place can be removed again', (tester) async {
      final feeds = await openPicker(tester, FakeDeviceArea(permitted: true));
      await tapVisible(tester, find.text('Use this place'));
      expect(find.text('Location added'), findsOneWidget);
      await tapVisible(tester, find.text('Listing'));
      await tapVisible(tester, find.byTooltip('Remove location'));

      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces, [null]);
      expect(feeds.createdKinds, [null], reason: 'the kind goes with the place');
    });

    testWidgets('never asks for the phone location unless told to go there, and refusing is fine', (tester) async {
      final area = FakeDeviceArea(grants: false);
      final feeds = await openPicker(tester, area);
      expect(area.asked, 0);

      await tapVisible(tester, find.text('Go to my area'));
      expect(area.asked, 1);
      expect(find.text('Allow location on your phone, or move the map yourself.'), findsOneWidget);

      await tapVisible(tester, find.text('Use this place'));
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Post'));
      expect(feeds.createdPlaces.single, isNotNull, reason: 'the middle of their city');
    });
  });
}
