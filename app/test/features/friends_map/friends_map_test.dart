import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/auth/auth_service.dart';
import 'package:procap/features/consent/consent_kind.dart';
import 'package:procap/features/friends_map/friends_map_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:procap/features/consent/consent_repository.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_network_repository.dart';
import '../../support/fake_consent_repository.dart';
import '../../support/fake_friends_map.dart';
import '../../support/pump_app.dart';

void main() {
  final ravi = MapFriend(id: 'r1', fullName: 'Ravi Meena', lat: 26.91, lng: 75.79, seenAt: DateTime.now().subtract(const Duration(hours: 2)));

  Future<void> openFriendsMap(
    WidgetTester tester, {
    required FakeConsentRepository consents,
    required FakeFriendsMapRepository friendsMap,
    required FakeDeviceArea deviceArea,
    FakeNetworkRepository? network,
  }) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, consents: consents, friendsMap: friendsMap, deviceArea: deviceArea, network: network);
    await tapInSettings(tester, 'My network');
    await tester.scrollUntilVisible(find.text('Friends map'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Friends map'));
    await tester.pumpAndSettle();
  }

  testWidgets('without the consent, one button turns it on, asks the phone, and shares the area', (tester) async {
    final consents = FakeConsentRepository(current: {ConsentKind.core: true});
    final friendsMap = FakeFriendsMapRepository();
    final deviceArea = FakeDeviceArea();
    await openFriendsMap(tester, consents: consents, friendsMap: friendsMap, deviceArea: deviceArea);

    await tester.tap(find.text('Show my area to my friends'));
    await tester.pumpAndSettle();

    expect(consents.recorded.last, {ConsentKind.location: true});
    expect(deviceArea.asked, 1);
    expect(friendsMap.myArea, isNotNull);
    expect(find.text('Show my area to my friends'), findsNothing);
  });

  testWidgets('friends who share their area are listed', (tester) async {
    await openFriendsMap(
      tester,
      consents: FakeConsentRepository(current: {ConsentKind.core: true, ConsentKind.location: true}),
      friendsMap: FakeFriendsMapRepository(friends: [ravi]),
      deviceArea: FakeDeviceArea(permitted: true),
    );

    await tester.scrollUntilVisible(find.text('Ravi Meena'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Ravi Meena'), findsOneWidget);
  });

  testWidgets('Hide my area from… hides it from one friend with a switch', (tester) async {
    final friendsMap = FakeFriendsMapRepository();
    await openFriendsMap(
      tester,
      consents: FakeConsentRepository(current: {ConsentKind.core: true, ConsentKind.location: true}),
      friendsMap: friendsMap,
      deviceArea: FakeDeviceArea(permitted: true),
      network: FakeNetworkRepository(friends: [samplePerson('v1', 'Vikram Singh')]),
    );

    await tester.scrollUntilVisible(find.text('Hide my area from…'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Hide my area from…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vikram Singh'));
    await tester.pumpAndSettle();

    expect(friendsMap.hidden, {'v1'});
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isTrue);
  });

  group('on app open', () {
    Future<FakeFriendsMapRepository> openApp({required bool locationConsent, required bool permitted}) async {
      final friendsMap = FakeFriendsMapRepository();
      final container = ProviderContainer(overrides: [
        authServiceProvider.overrideWithValue(FakeAuthService(isSignedIn: true)),
        consentRepositoryProvider.overrideWithValue(
          FakeConsentRepository(current: {ConsentKind.core: true, ConsentKind.location: locationConsent}),
        ),
        friendsMapRepositoryProvider.overrideWithValue(friendsMap),
        deviceAreaProvider.overrideWithValue(FakeDeviceArea(permitted: permitted)),
      ]);
      addTearDown(container.dispose);
      await container.read(areaReportProvider.future);
      return friendsMap;
    }

    test('the area is shared when the person allowed it and the phone has permission', () async {
      expect((await openApp(locationConsent: true, permitted: true)).myArea, isNotNull);
    });

    test('nothing is shared without the consent, and the phone is never asked', () async {
      expect((await openApp(locationConsent: false, permitted: true)).myArea, isNull);
      expect((await openApp(locationConsent: true, permitted: false)).myArea, isNull);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('the friends map and Hide my area from… meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await openFriendsMap(
        tester,
        consents: FakeConsentRepository(current: {ConsentKind.core: true, ConsentKind.location: true}),
        friendsMap: FakeFriendsMapRepository(friends: [ravi]),
        deviceArea: FakeDeviceArea(permitted: true),
        network: FakeNetworkRepository(friends: [samplePerson('v1', 'Vikram Singh')]),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.scrollUntilVisible(find.text('Hide my area from…'), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Hide my area from…'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
