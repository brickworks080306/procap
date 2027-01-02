import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/profile/person_screen.dart';
import 'package:procap/features/stories/story_shapes.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/core/video_picker.dart';
import 'package:procap/features/stories/stories_repository.dart';
import 'package:procap/features/stories/stories_row.dart';
import 'package:procap/features/stories/story_editor_screen.dart';
import 'package:procap/features/stories/story_video.dart';
import 'package:procap/features/stories/story_viewer_screen.dart';
import 'package:procap/l10n/app_localizations_en.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/fake_stories_repository.dart';
import '../../support/fake_video_picker.dart';
import '../../support/fake_levels_repository.dart';
import '../../support/pump_app.dart';

void main() {
  final realPicker = ImagePickerPlatform.instance;
  setUp(() => ImagePickerPlatform.instance = FakeImagePicker(photo: samplePhoto));
  tearDown(() => ImagePickerPlatform.instance = realPicker);

  Finder card(String label) => find.bySemanticsLabel(label);

  /// Taps the right side of the viewer: the next story.
  Future<void> tapNext(WidgetTester tester) async {
    final size = tester.getSize(find.byType(StoryViewerScreen));
    await tester.tapAt(Offset(size.width * 0.8, size.height / 2));
    await tester.pumpAndSettle();
  }

  testWidgets('the row shows your pin first, then people with unseen stories, then those already seen', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      stories: FakeStoriesRepository(row: [
        sampleStoryAuthor('seen', 'Kabir Rao', seen: true, minutesAgo: [30]),
        sampleStoryAuthor('new', 'Meera Iyer', minutesAgo: [240]),
      ]),
    );
    await openFeed(tester);

    final x = [for (final label in ['Add to your story', "Meera Iyer's story", "Kabir Rao's story"]) tester.getCenter(card(label).first).dx];
    expect(x, orderedEquals([...x]..sort()), reason: 'your pin, then unseen, then seen');
    // Each shows just a first name under its shape, as on Instagram.
    expect(find.text('Your story'), findsOneWidget);
    expect(find.text('Meera'), findsOneWidget);
    expect(find.text('Kabir'), findsOneWidget);
    final shapes = [
      for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
        if ((paint.painter ?? paint.foregroundPainter) case final ShapeOutline outline) outline.shape,
    ];
    expect(shapes, [hollowPinPath, housePath, housePath], reason: 'your story is a hollow pin, people you follow are houses');
  });

  testWidgets('watching plays each story, marks it seen, moves on to the next person and closes after the last', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository(row: [
      sampleStoryAuthor('meera', 'Meera Iyer', minutesAgo: [90, 60]),
      sampleStoryAuthor('rohit', 'Rohit Shah', minutesAgo: [300]),
    ]);
    await pumpProCapApp(tester, stories: stories, levels: FakeLevelsRepository(level: bronzeLevel));
    await openFeed(tester);

    await tester.tap(card("Meera Iyer's story"));
    await tester.pumpAndSettle();
    expect(find.byType(StoryViewerScreen), findsOneWidget);
    expect(find.textContaining('Meera Iyer', findRichText: true), findsOneWidget);
    expect(stories.seenIds, ['meera-0']);

    await tapNext(tester);
    expect(stories.seenIds, ['meera-0', 'meera-1']);
    await tapNext(tester);
    expect(find.textContaining('Rohit Shah', findRichText: true), findsOneWidget, reason: 'on to the next person');
    await tapNext(tester);

    expect(find.byType(StoryViewerScreen), findsNothing, reason: 'closes after the last story');
    expect(stories.seenIds, ['meera-0', 'meera-1', 'rohit-0']);
    final meeraCard = find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == "Meera Iyer's story");
    final meera = tester.widget<Text>(find.descendant(of: meeraCard, matching: find.text('Meera')));
    expect(meera.style?.color?.a, lessThan(1), reason: 'a seen story fades');
  });

  testWidgets('your own stories are never marked as seen by you', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository(row: [sampleStoryAuthor(FakeAuthService.userId, 'Asha Sharma', seen: true)]);
    await pumpProCapApp(tester, stories: stories, levels: FakeLevelsRepository(level: bronzeLevel));
    await openFeed(tester);

    await tester.tap(card('Your story'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your story', findRichText: true), findsOneWidget);
    expect(stories.seenIds, isEmpty);
  });

  testWidgets('adding a story from the gallery puts it on your card', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository();
    await pumpProCapApp(tester, stories: stories, levels: FakeLevelsRepository(level: bronzeLevel));
    await openFeed(tester);

    await tester.tap(card('Add to your story').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizationsEn().choosePhoto));
    await tester.pump();
    // The editor opens on the photo (reading its size and drawing the result are real work outside the test clock).
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    expect(find.byType(StoryEditorScreen), findsOneWidget);
    await tester.tap(find.text('Share to story'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pumpAndSettle();

    expect(stories.posted, hasLength(1));
    expect(find.text('Added to your story'), findsOneWidget);
    expect(card('Your story'), findsOneWidget, reason: 'your card now plays your story');
  });

  testWidgets('adding a video from the gallery posts it to your story as it is', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository();
    final videos = FakeVideoPicker();
    await pumpProCapApp(tester, stories: stories, videos: videos);
    await openFeed(tester);

    await tester.tap(card('Add to your story').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video from gallery'));
    await tester.pumpAndSettle();

    expect(videos.asked, [ImageSource.gallery]);
    expect(stories.postedVideos, [same(sampleVideo)]);
    expect(stories.posted, isEmpty, reason: 'videos skip the photo editor');
    expect(find.text('Added to your story'), findsOneWidget);
  });

  testWidgets('a video too long for a story says so and posts nothing', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository();
    await pumpProCapApp(tester, stories: stories, videos: FakeVideoPicker(error: const VideoTooLongException()));
    await openFeed(tester);

    await tester.tap(card('Add to your story').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record a video'));
    await tester.pumpAndSettle();

    expect(stories.postedVideos, isEmpty);
    expect(find.text('This video is longer than 60 seconds. Choose a shorter one.'), findsOneWidget);
  });

  testWidgets('a video story plays as a video, not a photo', (tester) async {
    usePhoneScreen(tester);
    final author = sampleStoryAuthor('asha', 'Asha');
    final video = Story(id: 'asha-v', mediaUrl: 'https://example.test/asha.mp4', isVideo: true, createdAt: DateTime.now(), seen: false);
    final stories = FakeStoriesRepository(row: [StoryAuthor(authorId: author.authorId, name: author.name, stories: [video])]);
    await pumpProCapApp(tester, stories: stories);
    await openFeed(tester);

    await tester.tap(card("Asha's story"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(StoryVideo), findsOneWidget, reason: 'played as a video, not loaded as a photo');
  });

  testWidgets('your own story shows who viewed it, latest first', (tester) async {
    usePhoneScreen(tester);
    final stories = FakeStoriesRepository(row: [sampleStoryAuthor(FakeAuthService.userId, 'Asha Sharma', seen: true, viewCount: 2)]);
    stories.viewers['${FakeAuthService.userId}-0'] = [
      StoryViewer(id: 'v1', name: 'Rohit Shah', viewedAt: DateTime.now().subtract(const Duration(minutes: 5))),
      StoryViewer(id: 'v2', name: 'Meera Iyer', viewedAt: DateTime.now().subtract(const Duration(hours: 2))),
    ];
    await pumpProCapApp(tester, stories: stories, levels: FakeLevelsRepository(level: bronzeLevel));
    await openFeed(tester);
    await tester.tap(card('Your story'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Viewed by 2'));
    await tester.pumpAndSettle();

    expect(find.text('Rohit Shah'), findsOneWidget);
    expect(find.text('Meera Iyer'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Rohit Shah')).dy, lessThan(tester.getTopLeft(find.text('Meera Iyer')).dy));
    expect(find.text('5m'), findsOneWidget);
  });

  testWidgets('tapping the name opens their profile, and Back returns to the story', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, stories: FakeStoriesRepository(row: [sampleStoryAuthor('meera', 'Meera Iyer')]));
    await openFeed(tester);
    await tester.tap(card("Meera Iyer's story"));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Meera Iyer', findRichText: true));
    await tester.pumpAndSettle();
    expect(tester.widget<PersonScreen>(find.byType(PersonScreen)).userId, 'meera');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PersonScreen), findsNothing);
    expect(find.byType(StoryViewerScreen), findsOneWidget);
  });

  testWidgets('a reply goes to the chat with the author and remembers the story; the story waits meanwhile', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository();
    final stories = FakeStoriesRepository(row: [sampleStoryAuthor('meera', 'Meera Iyer', minutesAgo: [90, 60])]);
    await pumpProCapApp(tester, stories: stories, chats: chats);
    await openFeed(tester);
    await tester.tap(card("Meera Iyer's story"));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '  Lovely flat! ');
    await tester.pumpAndSettle();
    await tapNext(tester);
    expect(stories.seenIds, ['meera-0'], reason: 'a tap while writing only puts the keyboard away');

    chats.sendError = Exception('offline');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('  Lovely flat! '), findsOneWidget, reason: 'what they wrote is kept after an error');

    chats.sendError = null;
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    final sent = chats.sent.last;
    expect((sent.conversationId, sent.body, sent.storyId), ('chat-with-meera', 'Lovely flat!', 'meera-0'));
    expect(find.text('  Lovely flat! '), findsNothing);
    expect(find.text('Sent'), findsOneWidget);

    await tapNext(tester);
    expect(stories.seenIds, ['meera-0', 'meera-1'], reason: 'and the stories go on');
  });

  testWidgets("a story with no views yet says so, and other people's stories show no viewers", (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      stories: FakeStoriesRepository(row: [
        sampleStoryAuthor(FakeAuthService.userId, 'Asha Sharma', seen: true),
        sampleStoryAuthor('meera', 'Meera Iyer'),
      ]),
    );
    await openFeed(tester);
    await tester.tap(card('Your story'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No views yet'));
    await tester.pumpAndSettle();
    expect(find.text('No one has viewed this story yet.'), findsOneWidget);

    await tester.tapAt(const Offset(20, 100));
    await tester.pumpAndSettle();
    final size = tester.getSize(find.byType(StoryViewerScreen));
    await tester.tapAt(Offset(size.width * 0.8, size.height / 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Meera Iyer', findRichText: true), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsNothing);
  });

  test('story ages are short, as on the cards', () {
    final l10n = AppLocalizationsEn();
    final now = DateTime(2026, 12, 5, 12);
    expect(storyAge(now.subtract(const Duration(minutes: 45)), now, l10n), '45m');
    expect(storyAge(now.subtract(const Duration(hours: 5, minutes: 10)), now, l10n), '5h');
  });

  test('the row puts you first, then unseen stories, then seen ones, newest first', () {
    final authors = sortStoryAuthors([
      sampleStoryAuthor('old-seen', 'A', seen: true, minutesAgo: [300]),
      sampleStoryAuthor('me', 'Me', minutesAgo: [500]),
      sampleStoryAuthor('new', 'B', minutesAgo: [5]),
      sampleStoryAuthor('older', 'C', minutesAgo: [200]),
    ], 'me');
    expect([for (final author in authors) author.authorId], ['me', 'new', 'older', 'old-seen']);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the Stories row and viewer meet the guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      usePhoneScreen(tester);
      await pumpProCapApp(tester, stories: FakeStoriesRepository(row: [sampleStoryAuthor('meera', 'Meera Iyer')]));
      await openFeed(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(card("Meera Iyer's story"));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }
}
