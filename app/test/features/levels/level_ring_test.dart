import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/levels/level_path.dart';
import 'package:procap/features/profile/profile_photo.dart';
import 'package:procap/features/search/search_repository.dart';
import 'package:procap/features/stories/story_shapes.dart';

import '../../support/fake_chat_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_levels_repository.dart';
import '../../support/fake_search_repository.dart';
import '../../support/fake_stories_repository.dart';
import '../../support/pump_app.dart';

/// The ring in a person's level colour around their photo: the feed, the chat list, stories and search.
void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const neha = 'b0000000-0000-0000-0000-000000000003';

  Iterable<Color?> rings(WidgetTester tester) => tester.widgetList<PersonSquare>(find.byType(PersonSquare)).map((photo) => photo.ring);

  testWidgets('feed photos are ringed in each author\'s level colour, fetched in one call for the page', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()
      ..personLevels[ravi] = 4
      ..personLevels[neha] = 2;
    await pumpProCapApp(
      tester,
      levels: levels,
      feeds: FakeFeedRepository(posts: [
        samplePost(id: 'p1', body: 'Ravi one'),
        samplePost(id: 'p2', body: 'Neha one', authorId: neha, authorName: 'Neha Jain'),
        samplePost(id: 'p3', body: 'Ravi two'),
      ]),
    );
    await openFeed(tester);

    expect(rings(tester), containsAll([levelColors[3], levelColors[1]]));
    expect(find.bySemanticsLabel(RegExp('^Gold')), findsWidgets);
    expect(levels.levelCalls, hasLength(1), reason: 'one call for every photo on screen, not one per photo');
    expect(levels.levelCalls.single.toSet(), containsAll([ravi, neha]));
  });

  testWidgets('a direct chat in the list is ringed in the other person\'s level colour', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()..personLevels[ravi] = 6;
    await pumpProCapApp(tester, levels: levels, chats: FakeChatRepository(chats: [sampleChat()]));
    await openMessages(tester);

    expect(rings(tester), contains(levelColors[5]));
    expect(find.bySemanticsLabel(RegExp('^Diamond')), findsOneWidget);
  });

  testWidgets('an unwatched story is outlined in its person\'s level colour; a watched one fades', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()
      ..personLevels['new'] = 4
      ..personLevels['seen'] = 4;
    await pumpProCapApp(
      tester,
      levels: levels,
      stories: FakeStoriesRepository(row: [
        sampleStoryAuthor('seen', 'Kabir Rao', seen: true),
        sampleStoryAuthor('new', 'Meera Iyer'),
      ]),
    );
    await openFeed(tester);

    final outlines = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((paint) => paint.foregroundPainter).whereType<ShapeOutline>();
    expect(outlines.where((outline) => outline.colour == levelColors[3]), hasLength(1), reason: "only Meera's unwatched story");
  });

  testWidgets('a person in search results is ringed in their level colour', (tester) async {
    usePhoneScreen(tester);
    final levels = FakeLevelsRepository()..personLevels[ravi] = 3;
    await pumpProCapApp(
      tester,
      levels: levels,
      search: FakeSearchRepository(hits: const [SearchHit(kind: SearchKind.person, id: ravi, title: 'Ravi Meena', city: 'jaipur')]),
    );
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ravi');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(rings(tester), contains(levelColors[2]));
    expect(find.bySemanticsLabel(RegExp('^Silver')), findsOneWidget);
  });
}
