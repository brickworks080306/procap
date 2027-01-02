import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/network/follow_button.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_network_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';

  FakeProfileRepository profilesWithRavi() => FakeProfileRepository(profileExists: true)
    ..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur);

  Future<void> openRavisProfile(WidgetTester tester, FakeNetworkRepository network) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      profiles: profilesWithRavi(),
      network: network,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
    );
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
  }

  Future<void> openMyNetwork(WidgetTester tester, FakeNetworkRepository network) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, network: network);
    await openFeed(tester);
    await tapInSettings(tester, 'My network');
  }

  testWidgets('Follow and Following', (tester) async {
    final network = FakeNetworkRepository();
    await openRavisProfile(tester, network);

    await tester.tap(find.descendant(of: find.byType(FollowButton), matching: find.text('Follow')));
    await tester.pumpAndSettle();
    expect(network.following, {ravi});
    await tester.tap(find.descendant(of: find.byType(FollowButton), matching: find.text('Following')));
    await tester.pumpAndSettle();
    expect(network.following, isEmpty);
  });

  testWidgets('My network: following a suggestion keeps them on the list as Following, even after scrolling away', (tester) async {
    final network = FakeNetworkRepository(
      suggestions: [for (var n = 0; n < 12; n++) samplePerson('n$n', 'Person $n')],
    );
    await openMyNetwork(tester, network);

    await tester.tap(find.widgetWithText(FilledButton, 'Follow').first);
    await tester.pumpAndSettle();
    expect(network.following, {'n0'});
    expect(find.text('Following'), findsOneWidget);

    final list = find.byType(Scrollable).last;
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Person 0'), findsNothing);
    await tester.drag(list, const Offset(0, 4000));
    await tester.pumpAndSettle();
    expect(find.text('Following'), findsOneWidget);
  });

  testWidgets('My network: friends are listed; with none, it says how to get them', (tester) async {
    await openMyNetwork(tester, FakeNetworkRepository());
    expect(find.text('No friends yet. When you and someone follow each other, they show here.'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('network screens meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final network = FakeNetworkRepository(
        suggestions: [samplePerson('n1', 'Neha Jain')],
        friends: [samplePerson('v1', 'Vikram Singh')],
      );
      await openMyNetwork(tester, network);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      // Friends come after the city's companies.
      await tester.scrollUntilVisible(find.text('Vikram Singh'), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Vikram Singh'));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
