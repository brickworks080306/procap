import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:procap/features/feed/feed_screen.dart';
import 'package:procap/features/feed/post_card.dart';

import '../../support/fake_comments_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

void main() {
  /// Taps the hashtag [text] inside a post's text, where it is part of a longer sentence.
  Future<void> tapHashtag(WidgetTester tester, String text) async {
    // Lift the first post clear of the floating menu at the bottom of the screen.
    await tester.drag(find.byType(PostCard).first, const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring(text));
    await tester.pumpAndSettle();
  }

  group('hashtagSegments', () {
    test('splits the text into plain parts and the tags the server found', () {
      expect(hashtagSegments('Plots near #Jaipur, call now #2BHK', ['jaipur', '2bhk']), [
        (text: 'Plots near ', tag: null),
        (text: '#Jaipur', tag: 'jaipur'),
        (text: ', call now ', tag: null),
        (text: '#2BHK', tag: '2bhk'),
      ]);
    });

    test('links only the tag part of a word, the way the server reads it', () {
      expect(hashtagSegments("#jaipur's best", ['jaipur']), [
        (text: '#jaipur', tag: 'jaipur'),
        (text: "'s best", tag: null),
      ]);
    });

    test('prefers the longest tag, and leaves words that are not tags alone', () {
      expect(hashtagSegments('#jaipurwala #notatag', ['jaipur', 'jaipurwala']), [
        (text: '#jaipurwala', tag: 'jaipurwala'),
        (text: ' #notatag', tag: null),
      ]);
    });

    test('a tag the server did not save is not linked, even when a saved tag starts the same way', () {
      expect(hashtagSegments('#jaipurplots and #jaipur', ['jaipur']), [
        (text: '#jaipurplots and ', tag: null),
        (text: '#jaipur', tag: 'jaipur'),
      ]);
    });

    test('Hindi tags work', () {
      expect(hashtagSegments('नया #जयपुर', ['जयपुर']), [(text: 'नया ', tag: null), (text: '#जयपुर', tag: 'जयपुर')]);
    });
  });

  testWidgets('tapping a hashtag in a post lists every post with that tag', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [
        samplePost(id: 'p1', body: 'Plots near Ajmer Road #Plots', tags: ['plots']),
        samplePost(id: 'p2', body: 'Flat for rent #rent', tags: ['rent']),
        samplePost(id: 'p3', body: 'More #plots in Jagatpura', tags: ['plots']),
      ]),
    );
    await openFeed(tester);

    await tapHashtag(tester, '#Plots');

    expect(find.byType(TagScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(AppBar), matching: find.text('#plots')), findsOneWidget);
    expect(find.textContaining('Ajmer Road', findRichText: true), findsOneWidget);
    expect(find.textContaining('Jagatpura', findRichText: true), findsOneWidget);
    expect(find.textContaining('Flat for rent', findRichText: true), findsNothing);
  });

  testWidgets('a tag with no posts says so', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'Only #rent', tags: ['rent'])]);
    await pumpProCapApp(tester, feeds: feeds);
    // A tag page reached from a link, for a tag nobody has used yet.
    unawaited(GoRouter.of(tester.element(find.byType(PostCard).first)).push('/home/tags/plots'));
    await tester.pumpAndSettle();

    expect(find.text('No posts with this tag yet.'), findsOneWidget);
  });

  testWidgets('liking a post on a tag page updates that page', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'New #plots', tags: ['plots'])]);
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);
    await tapHashtag(tester, '#plots');

    await tester.tap(find.byTooltip('Like').first);
    await tester.pumpAndSettle();

    expect(feeds.likedPostIds, {'p1'});
    expect(find.text('1 like'), findsOneWidget);
  });

  testWidgets('a like on a tag page shows on Home too, when going back', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'New #plots', tags: ['plots'])]));
    await openFeed(tester);
    await tapHashtag(tester, '#plots');

    await tester.tap(find.byTooltip('Like').first);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(TagScreen), findsNothing);
    expect(find.text('1 like'), findsOneWidget);
  });

  testWidgets('a comment written from a tag page counts on that page', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'New #plots', tags: ['plots'])]),
      comments: FakeCommentsRepository(),
    );
    await openFeed(tester);
    await tapHashtag(tester, '#plots');

    await tester.tap(find.byTooltip('Comment').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Comment'), 'Price?');
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(TagScreen), findsOneWidget);
    expect(find.text('1 comment'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('hashtags meet the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final feeds = FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'New #plots near #Jaipur', tags: ['plots', 'jaipur'])]);
      await pumpProCapApp(tester, feeds: feeds);
      await openFeed(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
