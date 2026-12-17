import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/core/home_shell.dart';
import 'package:procap/features/feed/post_viewer_screen.dart';
import 'package:procap/features/levels/level_path.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';
import 'package:procap/features/stories/story_editor_screen.dart';
import 'package:procap/l10n/app_localizations_en.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_stories_repository.dart';
import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

/// The Procap profile: the credential card, Posts / Thoughts / Achievements, Saved and Settings.
void main() {
  const me = FakeAuthService.userId;

  FakeFeedRepository myPostsAndRavis() => FakeFeedRepository(posts: [
        samplePost(id: 'p1', body: 'My villa listing', photoCount: 1, authorId: me, authorName: 'Asha Sharma'),
        samplePost(id: 'p2', body: 'Rates are rising in Vaishali', authorId: me, authorName: 'Asha Sharma'),
        samplePost(id: 'p3', body: 'Ravi plot photo', photoCount: 1),
        samplePost(id: 'p4', body: 'Ravi thought'),
      ]);

  Future<void> openProfile(WidgetTester tester, {FakeFeedRepository? feeds, FakeProfileRepository? profiles}) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: feeds, profiles: profiles);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
  }

  testWidgets('Posts shows only my photo posts, Thoughts only my text posts', (tester) async {
    await openProfile(tester, feeds: myPostsAndRavis());

    expect(find.bySemanticsLabel('My villa listing'), findsOneWidget);
    expect(find.bySemanticsLabel('Ravi plot photo'), findsNothing, reason: 'someone else\'s post');

    await tester.tap(find.text('Thoughts'));
    await tester.pumpAndSettle();
    expect(find.text('Rates are rising in Vaishali'), findsOneWidget);
    expect(find.text('Ravi thought'), findsNothing);
    expect(find.bySemanticsLabel('My villa listing'), findsNothing);

    await tester.tap(find.text('Achievements'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Add to portfolio'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Add to portfolio'), findsOneWidget);
  });

  testWidgets('the profile covers the + tab, so its own Create opens the same menu and the composer', (tester) async {
    await openProfile(tester, feeds: myPostsAndRavis());

    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Photo post'), findsOneWidget);

    await tester.tap(find.text('Write a post'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Write a post'), findsOneWidget);
  });

  testWidgets('someone else\'s profile has their Posts and Thoughts, without Edit, Boost or Create', (tester) async {
    const ravi = 'b0000000-0000-0000-0000-000000000002';
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: myPostsAndRavis(),
      profiles: FakeProfileRepository(profileExists: true)..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur),
    );
    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/home/people/$ravi');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.bySemanticsLabel('Ravi plot photo'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.bySemanticsLabel('My villa listing'), findsNothing, reason: 'my post, not Ravi\'s');

    await tester.tap(find.text('Thoughts'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi thought'), findsOneWidget);
    expect(find.text('Rates are rising in Vaishali'), findsNothing);
    expect(find.byTooltip('Edit'), findsNothing);
    expect(find.text('Boost post'), findsNothing);
    expect(find.text('Create new'), findsNothing);
  });

  testWidgets('the photo on someone\'s card is outlined in their level\'s colour, and says the level', (tester) async {
    const ravi = 'b0000000-0000-0000-0000-000000000002';
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()..personLevels[ravi] = 4;
    await pumpProCapApp(
      tester,
      levels: levels,
      profiles: FakeProfileRepository(profileExists: true)..profiles[ravi] = const Profile(id: ravi, fullName: 'Ravi Meena', city: City.jaipur),
    );
    GoRouter.of(tester.element(find.byType(ProcapDock))).go('/home/people/$ravi');
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(RegExp('^Gold')), findsOneWidget);
    final rings = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((box) => box.decoration).whereType<ShapeDecoration>();
    expect(rings.map((ring) => ring.shape).whereType<CircleBorder>().map((circle) => circle.side.color), contains(levelColors[3]));
  });

  testWidgets('the round photo on the card adds to your story, not a byte', (tester) async {
    usePhoneScreen(tester);
    final realPicker = ImagePickerPlatform.instance;
    ImagePickerPlatform.instance = FakeImagePicker(photo: samplePhoto);
    addTearDown(() => ImagePickerPlatform.instance = realPicker);
    final stories = FakeStoriesRepository();
    await pumpProCapApp(tester, stories: stories, levels: FakeLevelsRepository(level: bronzeLevel));
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Drop a byte'), findsNothing);

    await tester.tap(find.text('Add a story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizationsEn().choosePhoto));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.byType(StoryEditorScreen), findsOneWidget);
    await tester.tap(find.text('Share to story'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();

    expect(stories.posted, hasLength(1));
  });

  testWidgets('the card counts followers and following, next to experience, and each opens its list, with Follow buttons', (tester) async {
    usePhoneScreen(tester);
    final connections = FakeConnectionsRepository()..counts = (followers: 1200, following: 2);
    connections.followerList.add(samplePerson('r1', 'Ravi Meena'));
    await pumpProCapApp(tester, connections: connections);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('1.2k Followers'), findsOneWidget);
    expect(find.bySemanticsLabel('2 Following'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('1.2k Followers'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena'), findsOneWidget);
    await tester.tap(find.text('Follow'));
    await tester.pumpAndSettle();
    expect(connections.following, {'r1'}, reason: 'each row has its own Follow button');
    expect(find.text('Following'), findsOneWidget, reason: 'the button now says Following');
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('2 Following'));
    await tester.pumpAndSettle();
    expect(find.text('Not following anyone yet.'), findsOneWidget, reason: 'the list says so when it is empty');
  });

  testWidgets('a post saved from the viewer shows on Saved, and unsaving there takes it off at once', (tester) async {
    final feeds = myPostsAndRavis();
    await openProfile(tester, feeds: feeds);
    await tester.tap(find.bySemanticsLabel('My villa listing'));
    await tester.pumpAndSettle();
    expect(find.byType(PostViewerScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(feeds.savedPostIds, ['p1']);
    expect(find.byTooltip('Remove from saved'), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('My villa listing'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    expect(feeds.savedPostIds, isEmpty);
    expect(find.byTooltip('Save'), findsOneWidget);
  });

  testWidgets('Saved says how to save when it is empty', (tester) async {
    await openProfile(tester);
    await tester.tap(find.byTooltip('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing saved yet. Tap the bookmark on a post to keep it here.'), findsOneWidget);
  });

  testWidgets('a headline and bio typed in Edit profile show on the card, with the verified badge', (tester) async {
    final profiles = FakeProfileRepository(profileExists: true)
      ..profiles[me] = const Profile(id: me, fullName: 'Asha Sharma', city: City.jaipur, shareCode: 'ab3cd4ef', verified: true);
    await openProfile(tester, profiles: profiles);
    expect(find.text('RERA verified'), findsOneWidget);

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Headline (optional)'), 'Residential broker');
    await tester.enterText(find.widgetWithText(TextField, 'About you (optional)'), '  Plots and villas in Jaipur.  ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(profiles.profiles[me]?.headline, 'Residential broker');
    expect(profiles.profiles[me]?.bio, 'Plots and villas in Jaipur.', reason: 'trimmed');
    expect(find.text('Residential broker'), findsOneWidget);
    expect(find.text('Plots and villas in Jaipur.'), findsOneWidget);
  });

  testWidgets('Settings groups the account, appearance, notification and privacy rows', (tester) async {
    await openProfile(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Account'), findsOneWidget);
    for (final row in ['Edit profile', 'Get verified', 'Business account', 'My network', 'Groups', 'Appearance', 'Notifications', 'Privacy choices']) {
      await tester.scrollUntilVisible(find.widgetWithText(ListTile, row), 200, scrollable: find.byType(Scrollable).first);
      expect(find.widgetWithText(ListTile, row), findsOneWidget);
    }
    expect(find.text('Privacy'), findsOneWidget, reason: 'the Privacy group sits above Privacy choices');
  });
}
