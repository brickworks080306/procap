import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/view_tracker.dart';

import '../../support/fake_event_logger.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

void main() {
  late List<Map<String, Object?>> sent;
  List<Object?> eventsFor(String postId) => [
    for (final row in sent)
      if (row['subject_id'] == postId) row['name'],
  ];

  setUp(() => sent = []);

  Future<void> scrollPostsAway(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
  }

  testWidgets('a post that stayed on screen is logged as viewed', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      events: recordingEventLogger(sent),
      feeds: FakeFeedRepository(
        posts: [for (var i = 0; i < 25; i++) samplePost(id: 'p$i', minutesAgo: i)],
      ),
    );
    await openFeed(tester);

    await tester.pump(viewDwell + const Duration(milliseconds: 100));
    await scrollPostsAway(tester);

    expect(eventsFor('p0'), ['view']);
    expect(sent.firstWhere((row) => row['subject_id'] == 'p0'), containsPair('subject_type', 'post'));
  });

  testWidgets('a post scrolled past quickly is logged as skipped', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      events: recordingEventLogger(sent),
      feeds: FakeFeedRepository(
        posts: [for (var i = 0; i < 25; i++) samplePost(id: 'p$i', minutesAgo: i)],
      ),
    );
    // The app opens on the Feed, so the posts are already on screen.

    await scrollPostsAway(tester);

    expect(eventsFor('p0'), ['skip']);
  });

  testWidgets('liking a post is logged, unliking is not', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      events: recordingEventLogger(sent),
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
    );
    await openFeed(tester);

    await tester.tap(find.byTooltip('Like').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Like').first);
    await tester.pumpAndSettle();

    expect(eventsFor('p1'), ['like']);
  });

  testWidgets('sharing a post is logged', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      events: recordingEventLogger(sent),
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]),
    );
    await openFeed(tester);

    await tester.tap(find.byTooltip('Share').first);
    await tester.pumpAndSettle();

    expect(eventsFor('p1'), ['share']);
  });

  group('Not interested', () {
    Future<void> hideFirstPost(WidgetTester tester) async {
      usePhoneScreen(tester);
      await pumpProCapApp(
        tester,
        events: recordingEventLogger(sent),
        feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'Hide me'), samplePost(id: 'p2', body: 'Keep me')]),
      );
      await openFeed(tester);
      await tester.tap(find.byTooltip('More').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not interested'));
      await tester.pumpAndSettle();
    }

    testWidgets('takes the post off the feed at once, and tells the server once the Undo bar goes', (tester) async {
      await hideFirstPost(tester);

      expect(find.text('Hide me'), findsNothing);
      expect(find.text('Keep me'), findsOneWidget);
      expect(eventsFor('p1'), isNot(contains('hide')));

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(eventsFor('p1'), contains('hide'));
    });

    testWidgets('Undo brings the post back and tells the server nothing', (tester) async {
      await hideFirstPost(tester);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Hide me'), findsOneWidget);
      expect(eventsFor('p1'), isNot(contains('hide')));
    });
  });
}
