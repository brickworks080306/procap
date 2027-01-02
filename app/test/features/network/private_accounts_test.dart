import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/network/follow_button.dart';
import 'package:procap/features/network/follow_list_screen.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_network_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_notifications_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const locked = 'This account is private. Follow to see their posts.';
  const privateMe = Profile(id: FakeAuthService.userId, fullName: 'Asha Sharma', city: City.jaipur, privateAccount: true);

  Future<void> openRavisPrivateProfile(WidgetTester tester, FakeNetworkRepository network) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      profiles: FakeProfileRepository(profileExists: true)
        ..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur, privateAccount: true),
      network: network..privateAccounts.add(ravi),
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
    );
    await openFeed(tester);
    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
  }

  Finder followButtonText(String text) => find.descendant(of: find.byType(FollowButton), matching: find.text(text));

  testWidgets('a stranger sees the lock, and the follower lists stay shut', (tester) async {
    await openRavisPrivateProfile(tester, FakeNetworkRepository());

    expect(find.text(locked), findsOneWidget);
    await tester.tap(find.text('Followers'));
    await tester.pumpAndSettle();
    expect(find.byType(FollowListScreen), findsNothing);
  });

  testWidgets('Follow sends a request; tapping Requested takes it back, with Undo', (tester) async {
    final network = FakeNetworkRepository();
    await openRavisPrivateProfile(tester, network);

    await tester.tap(followButtonText('Follow'));
    await tester.pumpAndSettle();
    expect(network.requested, {ravi});
    expect(network.following, isEmpty);

    await tester.tap(followButtonText('Requested'));
    await tester.pumpAndSettle();
    expect(network.requested, isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(network.requested, {ravi});
    expect(followButtonText('Requested'), findsOneWidget);
  });

  testWidgets('an approved follower sees the profile', (tester) async {
    await openRavisPrivateProfile(tester, FakeNetworkRepository()..following.add(ravi));

    expect(find.text(locked), findsNothing);
  });

  testWidgets('Follow requests open from Notifications; Accept makes a follower', (tester) async {
    usePhoneScreen(tester);
    final network = FakeNetworkRepository()..followRequestList.add(samplePerson(ravi, 'Ravi Meena'));
    await pumpProCapApp(
      tester,
      network: network,
      profiles: FakeProfileRepository(profileExists: true)..profiles[FakeAuthService.userId] = privateMe,
      notifications: FakeNotificationsRepository(notifications: [sampleNotification(1, 'follow_requested', actorName: 'Ravi Meena')]),
    );
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena wants to follow you'), findsOneWidget);

    await tester.tap(find.text('Follow requests'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Accept'));
    await tester.pumpAndSettle();

    expect(network.followerList.single.id, ravi);
    expect(find.text('No follow requests'), findsOneWidget);
  });

  testWidgets('Delete on a follow request has Undo, and is sent only once the bar closes', (tester) async {
    usePhoneScreen(tester);
    final network = FakeNetworkRepository()..followRequestList.add(samplePerson(ravi, 'Ravi Meena'));
    await pumpProCapApp(tester, network: network, profiles: FakeProfileRepository(profileExists: true)..profiles[FakeAuthService.userId] = privateMe);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow requests'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsOneWidget);
    expect(network.followRequestList, hasLength(1));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Delete'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(network.followRequestList, isEmpty);
  });

  testWidgets('the Private account switch in Privacy choices saves at once', (tester) async {
    final profiles = FakeProfileRepository(profileExists: true);
    await pumpProCapApp(tester, profiles: profiles);
    await tapInSettings(tester, 'Privacy choices');

    await tester.tap(find.widgetWithText(SwitchListTile, 'Private account'));
    await tester.pumpAndSettle();

    expect(profiles.privateAccountSaved, isTrue);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Private account')).value, isTrue);
  });
}
