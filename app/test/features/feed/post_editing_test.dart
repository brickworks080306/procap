import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/post.dart';
import 'package:procap/features/feed/post_card.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

/// Editing your own post's text, as Instagram's Edit: from the "⋯" on the post, or the pencil on a thought.
void main() {
  const me = FakeAuthService.userId;

  Future<FakeFeedRepository> openFeed(WidgetTester tester, {List<Post>? posts}) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(
      posts: posts ??
          [
            samplePost(id: 'mine', authorId: me, minutesAgo: 5, body: 'Plots near #Vaishali'),
            samplePost(id: 'ravi', minutesAgo: 10, body: 'Ravi sells flats'),
          ],
    );
    await pumpProCapApp(tester, feeds: feeds);
    return feeds;
  }

  Finder moreOn(String text) => find.descendant(
        of: find.ancestor(of: find.textContaining(text), matching: find.byType(PostCard)),
        matching: find.byTooltip('More'),
      );

  Future<void> openEdit(WidgetTester tester, String text) async {
    await tester.tap(moreOn(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit post'));
    await tester.pumpAndSettle();
  }

  testWidgets('the author edits the text from the post menu; the feed shows it, marked Edited', (tester) async {
    final feeds = await openFeed(tester);
    await openEdit(tester, 'Plots near');

    expect(find.widgetWithText(TextField, 'Plots near #Vaishali'), findsOneWidget, reason: 'the box starts with the post as it is');
    await tester.enterText(find.byType(TextField), 'Plots near #Mansarovar, ready to move');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('ready to move'), findsOneWidget);
    expect(find.textContaining('Edited'), findsOneWidget);
    expect(feeds.posts.first.tags, ['mansarovar'], reason: 'the hashtags follow the new text');
  });

  testWidgets('someone else\'s post offers Not interested and Report, not Edit', (tester) async {
    await openFeed(tester);
    await tester.tap(moreOn('Ravi sells'));
    await tester.pumpAndSettle();

    expect(find.text('Edit post'), findsNothing);
    expect(find.text('Not interested'), findsOneWidget);
    await tester.tap(find.text('Report post'));
    await tester.pumpAndSettle();
    expect(find.text('Why are you reporting this?'), findsOneWidget);
  });

  testWidgets('a text post cannot be emptied, but a photo post can lose its text', (tester) async {
    await openFeed(tester, posts: [
      samplePost(id: 'text', authorId: me, minutesAgo: 5, body: 'Only words'),
      samplePost(id: 'photo', authorId: me, minutesAgo: 10, body: 'With a photo', photoCount: 1),
    ]);
    await openEdit(tester, 'Only words');
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(moreOn('With a photo'), 200, scrollable: find.byType(Scrollable).first);
    await openEdit(tester, 'With a photo');
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('With a photo'), findsNothing);
  });

  testWidgets('a failed save keeps the sheet open with the text, and says what went wrong', (tester) async {
    final feeds = await openFeed(tester);
    feeds.editError = Exception('offline');
    await openEdit(tester, 'Plots near');
    await tester.enterText(find.byType(TextField), 'New words');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'New words'), findsOneWidget);
    expect(find.text('Edit post'), findsOneWidget, reason: 'still open, to try again');
    expect(feeds.posts.first.body, 'Plots near #Vaishali');
  });

  testWidgets('the pencil on the top thought edits it in place', (tester) async {
    await openFeed(tester, posts: [samplePost(id: 't1', authorId: me, minutesAgo: 5, body: 'Old headline. Old rest.')]);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thoughts').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -350));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit post'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'New headline. New rest.');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final topCard = find.byWidgetPredicate((widget) => widget is ExcludeSemantics && !widget.excluding);
    expect(find.descendant(of: topCard, matching: find.text('New headline.')), findsOneWidget);
    expect(find.descendant(of: topCard, matching: find.textContaining('Edited')), findsOneWidget);
  });
}
