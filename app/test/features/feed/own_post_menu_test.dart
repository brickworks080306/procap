import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/post_card.dart';
import 'package:procap/features/feed/post_viewer_screen.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

/// Your own post's "⋯", as Instagram's: Edit, Archive and Delete, with Undo; archived posts in Settings → Archive.
void main() {
  const me = FakeAuthService.userId;

  FakeFeedRepository feedsWithMine() => FakeFeedRepository(
        posts: [
          samplePost(id: 'mine', authorId: me, minutesAgo: 5, body: 'My villa listing', photoCount: 1),
          samplePost(id: 'ravi', minutesAgo: 10, body: 'Ravi sells flats'),
        ],
      );

  Finder moreOn(String text) => find.descendant(
        of: find.ancestor(of: find.textContaining(text), matching: find.byType(PostCard)),
        matching: find.byTooltip('More'),
      );

  Future<FakeFeedRepository> openMenuOnMyPost(WidgetTester tester) async {
    usePhoneScreen(tester);
    final feeds = feedsWithMine();
    await pumpProCapApp(tester, feeds: feeds);
    await tester.tap(moreOn('My villa listing'));
    await tester.pumpAndSettle();
    return feeds;
  }

  /// Lets the Undo bar close by itself, which sends the change.
  Future<void> letUndoBarClose(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('my post offers Edit, Archive and Delete', (tester) async {
    await openMenuOnMyPost(tester);
    expect(find.text('Edit post'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('someone else\'s post offers none of them', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'ravi', body: 'Ravi sells flats')]));
    await tester.tap(moreOn('Ravi sells flats'));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Archive'), findsNothing);
    expect(find.text('Report post'), findsOneWidget);
  });

  testWidgets('Delete takes the post off at once and deletes it once the Undo bar has gone', (tester) async {
    final feeds = await openMenuOnMyPost(tester);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('My villa listing'), findsNothing);
    expect(find.text('Post deleted'), findsOneWidget);
    expect(feeds.deletedPostIds, isEmpty, reason: 'nothing is sent while Undo is still offered');

    await letUndoBarClose(tester);
    expect(feeds.deletedPostIds, ['mine']);
    expect(find.text('My villa listing'), findsNothing);
  });

  testWidgets('Undo puts the deleted post back where it was, and nothing is deleted', (tester) async {
    final feeds = await openMenuOnMyPost(tester);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await letUndoBarClose(tester);

    expect(find.text('My villa listing'), findsOneWidget);
    expect(feeds.deletedPostIds, isEmpty);
  });

  testWidgets('if deleting fails, the post comes back and the error says what to do', (tester) async {
    final feeds = await openMenuOnMyPost(tester);
    feeds.ownPostError = Exception('offline');

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await letUndoBarClose(tester);

    expect(find.text('My villa listing'), findsOneWidget);
    expect(find.text("That didn't go through. Try again in a minute."), findsOneWidget);
  });

  testWidgets('an archived post leaves the feed, shows only in Settings → Archive, and goes back on my profile', (
    tester,
  ) async {
    final feeds = await openMenuOnMyPost(tester);

    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('My villa listing'), findsNothing);
    await letUndoBarClose(tester);
    expect(feeds.archivedPosts.map((post) => post.id), ['mine']);

    await tapInSettings(tester, 'Archive');
    expect(find.text('My villa listing'), findsOneWidget);

    await tester.tap(moreOn('My villa listing'));
    await tester.pumpAndSettle();
    expect(find.text('Edit post'), findsNothing, reason: 'in the archive the post is only put back or deleted');
    await tester.tap(find.text('Show on profile'));
    await tester.pumpAndSettle();

    expect(find.text('Back on your profile'), findsOneWidget);
    expect(find.text('Posts you archive show here. Only you can see them.'), findsOneWidget);
    expect(feeds.posts.map((post) => post.id), contains('mine'));
  });

  testWidgets('the full-screen view of my photo post from my profile has the same menu', (tester) async {
    usePhoneScreen(tester);
    final feeds = feedsWithMine();
    await pumpProCapApp(tester, feeds: feeds);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('My villa listing'));
    await tester.pumpAndSettle();
    expect(find.byType(PostViewerScreen), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await letUndoBarClose(tester);

    expect(feeds.deletedPostIds, ['mine']);
  });
}
