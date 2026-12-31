import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/chat/chat_message.dart';
import 'package:procap/features/feed/comments_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_chat_repository.dart';
import '../../support/fake_comments_repository.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_file_sharer.dart';
import '../../support/fake_live_post_counts.dart';
import '../../support/pump_app.dart';

void main() {
  const postId = 'p1';
  const postThread = (postId: postId, parentId: null);

  Finder likeButton() => find.byTooltip('Like').first;

  Future<void> openComments(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Comment').first);
    await tester.pumpAndSettle();
  }

  Future<void> sendComment(WidgetTester tester, String text) async {
    await tester.enterText(find.widgetWithText(TextField, 'Comment'), text);
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
  }

  testWidgets('a post shows how many likes and comments it has', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId, likeCount: 12, commentCount: 1)]));
    await openFeed(tester);

    expect(find.text('12 likes · 1 comment'), findsOneWidget);
  });

  testWidgets('likes and comments by others show up while the post is on screen, without reloading', (tester) async {
    usePhoneScreen(tester);
    final live = FakeLivePostCounts();
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [samplePost(id: postId, likeCount: 12, commentCount: 1)]),
      livePostCounts: live,
    );
    await openFeed(tester);
    expect(live.watched, contains(postId));

    live.send(postId, (likes: 13, comments: 2));
    await tester.pumpAndSettle();

    expect(find.text('13 likes · 2 comments'), findsOneWidget);
  });

  testWidgets('tapping Like likes the post at once, and tapping again takes it back', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(posts: [samplePost(id: postId)]);
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);

    await tester.tap(likeButton());
    await tester.pumpAndSettle();
    expect(feeds.likedPostIds, {postId});
    expect(find.text('1 like'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);

    await tester.tap(likeButton());
    await tester.pumpAndSettle();
    expect(feeds.likedPostIds, isEmpty);
    expect(find.text('1 like'), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  testWidgets('if a like cannot be saved, it is taken back and the person is told why', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(posts: [samplePost(id: postId, likeCount: 4)])
      ..likeError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);

    await tester.tap(likeButton());
    await tester.pumpAndSettle();

    expect(find.text('4 likes'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('Comment opens the comments, oldest first', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()
      ..threads[postThread] = [sampleComment(id: 'c1', minutesAgo: 30), sampleComment(id: 'c2', body: 'Sector 26?', minutesAgo: 2)];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);

    await openComments(tester);

    expect(find.byType(CommentsScreen), findsOneWidget);
    expect(find.text('30 min ago'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Comment c1')).dy,
      lessThan(tester.getTopLeft(find.text('Sector 26?')).dy),
      reason: 'oldest first, like a conversation',
    );
  });

  testWidgets('a heart on each comment likes it at once with its count, and a second tap takes it back', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()..threads[postThread] = [sampleComment(id: 'c1', body: 'Great plot', likeCount: 2)];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);
    final commentHeart = find.descendant(of: find.byType(CommentsScreen), matching: find.byTooltip('Like'));

    expect(find.descendant(of: find.byType(CommentsScreen), matching: find.text('2')), findsOneWidget);
    await tester.tap(commentHeart);
    await tester.pumpAndSettle();
    expect(comments.liked, {'c1'});
    expect(find.descendant(of: find.byType(CommentsScreen), matching: find.text('3')), findsOneWidget);

    await tester.tap(commentHeart);
    await tester.pumpAndSettle();
    expect(comments.liked, isEmpty);
    expect(find.descendant(of: find.byType(CommentsScreen), matching: find.text('2')), findsOneWidget);
  });

  testWidgets('if a comment like cannot be saved, the heart goes back and the person is told why', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()
      ..threads[postThread] = [sampleComment(id: 'c1')]
      ..likeError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await tester.tap(find.descendant(of: find.byType(CommentsScreen), matching: find.byTooltip('Like')));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(CommentsScreen), matching: find.byIcon(Icons.favorite)), findsNothing);
    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('a post with no comments invites the first one', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]));
    await openFeed(tester);

    await openComments(tester);

    expect(find.text('No comments yet. Be the first to comment!'), findsOneWidget);
  });

  testWidgets('a new comment shows at once, and the feed counts it', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository();
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await sendComment(tester, '  Interested, please call  ');

    expect(comments.threads[postThread]?.single.body, 'Interested, please call');
    expect(find.text('Interested, please call'), findsOneWidget);
    expect(find.text('Asha Sharma'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, isEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 comment'), findsOneWidget);
  });

  testWidgets('Reply answers a comment, and the reply shows under it', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()..threads[postThread] = [sampleComment(id: 'c1', body: 'Which sector?')];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    expect(find.text('Replying to Ravi Meena'), findsOneWidget);
    await sendComment(tester, 'Sector 26');

    expect(comments.threads[(postId: postId, parentId: 'c1')]?.single.body, 'Sector 26');
    expect(comments.threads[postThread], hasLength(1), reason: 'a reply is not a new top-level comment');
    expect(find.text('Replying to Ravi Meena'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Sector 26')).dx,
      greaterThan(tester.getTopLeft(find.text('Which sector?')).dx),
      reason: 'replies are indented under their comment',
    );
  });

  testWidgets('a reply can be cancelled before sending', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()..threads[postThread] = [sampleComment(id: 'c1')];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await tester.tap(find.text('Reply'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancel reply'));
    await tester.pumpAndSettle();
    await sendComment(tester, 'A new comment');

    expect(comments.threads[postThread], hasLength(2));
  });

  testWidgets('replies stay hidden until the person asks to see them', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()
      ..threads[postThread] = [sampleComment(id: 'c1', replyCount: 2)]
      ..threads[(postId: postId, parentId: 'c1')] = [sampleComment(id: 'r1'), sampleComment(id: 'r2')];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    expect(find.text('Comment r1'), findsNothing);
    await tester.tap(find.text('View 2 replies'));
    await tester.pumpAndSettle();

    expect(find.text('Comment r1'), findsOneWidget);
    expect(find.text('Comment r2'), findsOneWidget);
  });

  testWidgets('comments load 20 at a time as the person scrolls, without repeats', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()
      ..threads[postThread] = [for (var i = 0; i < 25; i++) sampleComment(id: 'c$i', minutesAgo: 60 - i)];
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await tester.scrollUntilVisible(find.text('Comment c24'), 300, scrollable: find.byType(Scrollable).first);

    expect(find.text('Comment c24'), findsOneWidget);
    expect(comments.fetchCalls[postThread], 2);
  });

  testWidgets('a comment that fails to send keeps the text and says what to do', (tester) async {
    usePhoneScreen(tester);
    final comments = FakeCommentsRepository()..addError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: postId)]), comments: comments);
    await openFeed(tester);
    await openComments(tester);

    await sendComment(tester, 'Interested');

    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
    expect(find.text('Interested'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('likes and comments meet the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final comments = FakeCommentsRepository()..threads[postThread] = [sampleComment(id: 'c1', replyCount: 1)];
      await pumpProCapApp(
        tester,
        feeds: FakeFeedRepository(posts: [samplePost(id: postId, likeCount: 3, commentCount: 1, likedByMe: true)]),
        comments: comments,
      );
      await openFeed(tester);

      Future<void> expectGuidelines() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await expectGuidelines();
      await openComments(tester);
      await tester.tap(find.text('Reply'));
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pumpAndSettle();
      await expectGuidelines();
    });
  }

  testWidgets('Save on a Feed post keeps it for the Saved screen, and a second tap unsaves it', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'Plot near the ring road')]);
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);

    await tester.tap(find.byTooltip('Save').first);
    await tester.pumpAndSettle();
    expect(feeds.savedPostIds, ['p1']);
    expect(find.byTooltip('Remove from saved'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove from saved'));
    await tester.pumpAndSettle();
    expect(feeds.savedPostIds, isEmpty);
  });

  testWidgets('Share hands the post and your invite link to the share sheet', (tester) async {
    usePhoneScreen(tester);
    final sharer = FakeFileSharer();
    await pumpProCapApp(tester, fileSharer: sharer, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'Plot near the ring road')]));
    await openFeed(tester);

    await tester.tap(find.byTooltip('Share').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share to other apps'));
    await tester.pumpAndSettle();

    expect(sharer.sharedTexts.single, startsWith('Plot near the ring road'));
    expect(sharer.sharedTexts.single, contains('Ravi Meena on ProCap: https://'));
    expect(find.text('Send to'), findsNothing, reason: 'the sheet closes');
  });

  testWidgets('Share sends the post as a card, with a message, to everyone ticked: chats and people you follow', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository(chats: [sampleChat(otherName: 'Ravi Meena')]);
    final connections = FakeConnectionsRepository();
    connections.followingList.addAll([samplePerson('n1', 'Neha Jain'), samplePerson('b0000000-0000-0000-0000-000000000002', 'Ravi Meena')]);
    await pumpProCapApp(
      tester,
      chats: chats,
      connections: connections,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'Plot near the ring road')]),
    );
    await openFeed(tester);

    await tester.tap(find.byTooltip('Share').first);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(find.descendant(of: sheet, matching: find.text('Ravi Meena')), findsOneWidget, reason: 'a chat partner you follow shows once');
    expect(find.descendant(of: sheet, matching: find.widgetWithText(TextField, 'Write a message…')), findsNothing, reason: 'the message box waits for a pick');

    await tester.tap(find.descendant(of: sheet, matching: find.text('Ravi Meena')));
    await tester.enterText(find.descendant(of: sheet, matching: find.widgetWithText(TextField, 'Search people and chats')), 'neh');
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet, matching: find.text('Ravi Meena')), findsNothing, reason: 'search keeps only matching names');
    await tester.tap(find.descendant(of: sheet, matching: find.text('Neha Jain')));
    await tester.enterText(find.descendant(of: sheet, matching: find.widgetWithText(TextField, 'Search people and chats')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.descendant(of: sheet, matching: find.text('Nobody matches.')), findsOneWidget);
    await tester.enterText(find.descendant(of: sheet, matching: find.byType(TextField).first), '');
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.enterText(find.descendant(of: sheet, matching: find.widgetWithText(TextField, 'Write a message…')), '  Worth a visit  ');
    await tester.tap(find.descendant(of: sheet, matching: find.text('Send')));
    await tester.pumpAndSettle();

    expect(chats.sent.map((message) => message.conversationId), ['chat-with-b0000000-0000-0000-0000-000000000002', 'chat-with-n1'],
        reason: 'a new chat opens with someone you follow');
    for (final message in chats.sent) {
      expect((message.kind, message.postId, message.body), (MessageKind.post, 'p1', 'Worth a visit'));
    }
    expect(find.byType(BottomSheet), findsNothing, reason: 'the sheet closes once all are sent');
    expect(find.text('Sent'), findsOneWidget);
  });
}
