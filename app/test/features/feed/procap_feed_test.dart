import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/bytes/byte_viewer_screen.dart';
import 'package:procap/features/bytes/bytes_repository.dart';
import 'package:procap/features/feed/post_viewer_screen.dart';
import 'package:procap/features/nearby/nearby_repository.dart';
import 'package:procap/features/questions/question.dart';
import 'package:procap/features/companies/explore_city_screen.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_bytes_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_friends_map.dart';
import '../../support/fake_nearby_repository.dart';
import '../../support/fake_questions_repository.dart';
import '../../support/pump_app.dart';

/// Explore's pills, Map (nearby postings) and Q&A; Explore's photo grid and its viewer; Bytes in Messages.
void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';

  ByteSummary byte(String id, {bool opened = false, String caption = 'Site visit today'}) => ByteSummary(
    id: id,
    authorId: ravi,
    authorName: 'Ravi Meena',
    shape: ByteShape.star,
    caption: caption,
    createdAt: DateTime.now(),
    opened: opened,
  );

  Question question(
    String id,
    String title, {
    int upvotes = 0,
    String? accepted,
    QaTopic topic = QaTopic.reraLegal,
    String author = ravi,
  }) => Question(
    id: id,
    authorId: author,
    authorName: author == ravi ? 'Ravi Meena' : 'Asha Sharma',
    topic: topic,
    title: title,
    upvoteCount: upvotes,
    answerCount: 0,
    acceptedAnswerId: accepted,
    createdAt: DateTime.now(),
    upvotedByMe: false,
  );

  /// Opens Explore and taps its [label] pill (Map, Communities or Q&A).
  Future<void> tapPill(WidgetTester tester, String label) async {
    await openExplore(tester);
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> scrollToPhotos(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
  }

  group('photo grid', () {
    testWidgets('shows only posts with photos, and a tile opens them full screen', (tester) async {
      await pumpProCapApp(
        tester,
        feeds: FakeFeedRepository(
          posts: [
            samplePost(id: 'p1', body: 'Plot in Mansarovar', photoCount: 2),
            samplePost(id: 'p2', body: 'Just a thought'),
            samplePost(id: 'p3', body: 'Villa in Vaishali', photoCount: 1),
          ],
        ),
      );
      await openExplore(tester);

      expect(find.bySemanticsLabel('Plot in Mansarovar'), findsOneWidget);
      expect(find.bySemanticsLabel('Villa in Vaishali'), findsOneWidget);
      expect(find.bySemanticsLabel('Just a thought'), findsNothing, reason: 'text-only posts live on the Feed');

      // The photos sit under the Map, Communities and Q&A pills; bring them above the floating menu.
      await scrollToPhotos(tester);
      await tester.tap(find.bySemanticsLabel('Plot in Mansarovar'));
      await tester.pumpAndSettle();
      expect(find.byType(PostViewerScreen), findsOneWidget);
      expect(find.text('Plot in Mansarovar'), findsOneWidget);
    });

    testWidgets('a like in the viewer is saved and counted', (tester) async {
      final feeds = FakeFeedRepository(
        posts: [samplePost(id: 'p1', body: 'Plot', photoCount: 1, likeCount: 4)],
      );
      await pumpProCapApp(tester, feeds: feeds);
      await openExplore(tester);
      await scrollToPhotos(tester);
      await tester.tap(find.bySemanticsLabel('Plot'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Like'));
      await tester.pumpAndSettle();

      expect(feeds.likedPostIds, contains('p1'));
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('with no photo posts, invites the first one', (tester) async {
      await pumpProCapApp(tester);
      await openExplore(tester);
      expect(find.text('No photos yet. Tap + to post the first one.'), findsOneWidget);
    });
    testWidgets('Explore lays photos out as a bento grid: a big tile, then two small ones beside it', (tester) async {
      usePhoneScreen(tester);
      await pumpProCapApp(
        tester,
        feeds: FakeFeedRepository(
          posts: [for (var i = 1; i <= 4; i++) samplePost(id: 'p$i', body: 'Photo $i', photoCount: 1)],
        ),
      );
      await openExplore(tester);

      final big = tester.getRect(find.bySemanticsLabel('Photo 1'));
      final small = tester.getRect(find.bySemanticsLabel('Photo 2'));
      expect(big.width, greaterThan(small.width * 1.8));
      expect(small.left, greaterThan(big.right), reason: 'the small ones sit beside the big one');
      expect(
        tester.getRect(find.bySemanticsLabel('Photo 3')).top,
        greaterThan(small.bottom),
        reason: 'stacked under each other',
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  });

  group('Bytes', () {
    testWidgets('a byte opens once, full screen, then shows as opened and cannot open again', (tester) async {
      final bytes = FakeBytesRepository(row: [byte('b1')]);
      await pumpProCapApp(tester, bytes: bytes);
      await openMessages(tester);
      expect(find.text('Bytes'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Ravi Meena'));
      await tester.pumpAndSettle();
      expect(find.byType(ByteViewerScreen), findsOneWidget);
      expect(find.text('Site visit today'), findsOneWidget);

      // It closes by itself once the photo has shown; in tests the photo fails to load. A tap on the last one closes.
      await tester.tapAt(const Offset(200, 400));
      await tester.pumpAndSettle();

      expect(find.byType(ByteViewerScreen), findsNothing);
      expect(find.bySemanticsLabel('Ravi Meena, Opened'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Ravi Meena, Opened'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(ByteViewerScreen), findsNothing, reason: 'a byte opens only once');
    });

    testWidgets('a tap opens the next unopened byte, skipping ones that are gone; Back leaves the rest unopened', (tester) async {
      final bytes = FakeBytesRepository(
        row: [
          byte('b1', caption: 'First'),
          byte('b2', caption: 'Seen', opened: true),
          byte('b3', caption: 'Gone'),
          byte('b4', caption: 'Fourth'),
          byte('b5', caption: 'Fifth'),
        ],
      );
      await pumpProCapApp(tester, bytes: bytes);
      await openMessages(tester);
      await tester.tap(find.bySemanticsLabel('Ravi Meena').first);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);

      bytes.row.removeWhere((byte) => byte.id == 'b3');
      await tester.tapAt(const Offset(200, 400));
      await tester.pumpAndSettle();
      expect(find.text('Fourth'), findsOneWidget);

      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(ByteViewerScreen), findsNothing);
      expect(bytes.row.last.opened, isFalse, reason: 'Back does not use up the next byte');
    });

    testWidgets('without bytes from people you follow, says where they will show', (tester) async {
      await pumpProCapApp(tester);
      await openMessages(tester);
      expect(find.text('Bytes from people you follow show here'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^Drop a byte')), findsOneWidget);
    });

    testWidgets('Your bytes stays after your bytes expire, and lists the earlier ones for you', (tester) async {
      final bytes = FakeBytesRepository()
        ..history.add(
          MyByte(
            id: 'old',
            shape: ByteShape.star,
            caption: 'Last week site',
            createdAt: DateTime(2026, 11, 20, 10),
            expiresAt: DateTime(2026, 11, 21, 10),
            photoUrl: 'https://example.test/old.jpg',
          ),
        );
      await pumpProCapApp(tester, bytes: bytes);
      await openMessages(tester);

      // No byte is live, so no live count; the button still opens the history.
      await tester.tap(find.bySemanticsLabel('Your bytes'));
      await tester.pumpAndSettle();
      expect(find.text('Earlier'), findsOneWidget);
      expect(find.text('Live now'), findsNothing);
      // The year is added once it is no longer this year, so only the start is fixed.
      expect(find.bySemanticsLabel(RegExp('^Last week site, Nov 20')), findsOneWidget);
    });
  });

  group('Explore tiles', () {
    testWidgets(
      'Explore opens Map, Communities, Q&A and Companies, and Back returns to Explore; the Feed has no menu',
      (tester) async {
        await pumpProCapApp(tester);
        expect(find.byTooltip('Menu'), findsNothing);
        expect(find.text('Map'), findsNothing);

        await openExplore(tester);
        for (final text in ['Map', 'Communities', 'Q&A', 'Companies']) {
          expect(find.text(text), findsOneWidget);
        }
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.tap(find.text('Communities'));
        await tester.pumpAndSettle();
        expect(find.text('Create a community'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Q&A'));
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(AppBar), matching: find.text('Q&A')), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Communities'), findsOneWidget, reason: 'back on Explore');

        await tester.tap(find.text('Companies'));
        await tester.pumpAndSettle();
        expect(find.byType(ExploreCityScreen), findsOneWidget, reason: 'companies and projects by city');
      },
    );
  });

  group('Map', () {
    testWidgets('asks for location first, then lists postings within the chosen distance', (tester) async {
      final area = FakeDeviceArea();
      final nearby = FakeNearbyRepository(
        postings: [
          NearbyPost(
            post: samplePost(id: 'n1', body: '2 BHK for rent'),
            distanceMetres: 800,
            kind: ListingKind.rental,
            pricePaise: 1500000,
            locality: 'Malviya Nagar',
          ),
          NearbyPost(
            post: samplePost(id: 'n2', body: 'Plot on Ajmer Road'),
            distanceMetres: 4200,
            kind: ListingKind.listing,
          ),
        ],
      );
      await pumpProCapApp(tester, deviceArea: area, nearby: nearby);

      await tapPill(tester, 'Map');
      expect(find.text('Allow location to see postings near you.'), findsOneWidget);
      await tester.tap(find.text('Allow location'));
      await tester.pumpAndSettle();
      expect(area.asked, 1);

      expect(find.text('1 posting within 3 km'), findsOneWidget);
      expect(find.text('2 BHK for rent'), findsOneWidget);
      expect(find.text('Malviya Nagar'), findsOneWidget);
      expect(find.text('Plot on Ajmer Road'), findsNothing);

      await tester.tap(find.text('5 km'));
      await tester.pumpAndSettle();
      expect(find.text('2 postings within 5 km'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Listings'));
      await tester.pumpAndSettle();
      expect(find.text('2 BHK for rent'), findsNothing);
      expect(find.text('Plot on Ajmer Road'), findsOneWidget);
    });

    testWidgets('in Hindi on a small phone the distance choices read in Hindi and fit', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpProCapApp(tester, savedSettings: const {'language': 'hi'}, deviceArea: FakeDeviceArea());

      await tester.tap(find.byTooltip('खोजें'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('मैप'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('लोकेशन की अनुमति दें'));
      await tester.pumpAndSettle();

      expect(find.text('3 किमी'), findsOneWidget);
      expect(find.text('3 km'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Q&A', () {
    testWidgets('lists questions by Top, and Unsolved hides solved ones', (tester) async {
      await pumpProCapApp(
        tester,
        questions: FakeQuestionsRepository(
          questions: [
            question('q1', 'Is RERA needed for a small plot?', upvotes: 2),
            question('q2', 'How much stamp duty in Jaipur?', upvotes: 9, accepted: 'a1', topic: QaTopic.taxesFees),
          ],
        ),
      );
      await tapPill(tester, 'Q&A');

      final top = tester.getTopLeft(find.text('How much stamp duty in Jaipur?')).dy;
      expect(
        top < tester.getTopLeft(find.text('Is RERA needed for a small plot?')).dy,
        isTrue,
        reason: 'most upvoted first',
      );
      expect(find.text('Solved'), findsOneWidget);

      await tester.tap(find.text('Unsolved'));
      await tester.pumpAndSettle();
      expect(find.text('How much stamp duty in Jaipur?'), findsNothing);
      expect(find.text('Is RERA needed for a small plot?'), findsOneWidget);
    });

    testWidgets('asking a question opens it; a short question is refused on the phone first', (tester) async {
      final questions = FakeQuestionsRepository();
      await pumpProCapApp(tester, questions: questions);
      await tapPill(tester, 'Q&A');
      expect(find.text('No questions yet. Ask the first one!'), findsOneWidget);

      await tester.tap(find.text('Ask a question'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home loans'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Your question'), 'Loan?');
      await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
      await tester.pumpAndSettle();
      expect(find.text('Write at least 10 letters'), findsOneWidget);
      expect(questions.stored, isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Your question'),
        'Which bank gives the best home loan?',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Ask'));
      await tester.pumpAndSettle();

      expect(questions.stored.single.topic, QaTopic.homeLoans);
      expect(find.text('Which bank gives the best home loan?'), findsOneWidget);
      expect(find.text('No answers'), findsOneWidget);
    });

    testWidgets('the asker marks an answer as solved; nobody else sees that button', (tester) async {
      final questions = FakeQuestionsRepository(
        questions: [
          question('q1', 'Is RERA needed for a small plot?', author: FakeAuthService.userId),
          question('q2', 'Someone else\'s question here?'),
        ],
      );
      await pumpProCapApp(tester, questions: questions);
      await tapPill(tester, 'Q&A');

      await tester.tap(find.text('Is RERA needed for a small plot?'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Yes, if it is part of a project.');
      await tester.tap(find.byTooltip('Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Yes, if it is part of a project.'), findsOneWidget);

      await tester.tap(find.text('Mark as solved'));
      await tester.pumpAndSettle();
      expect(questions.stored.first.isSolved, isTrue);
      expect(find.text('Solved'), findsOneWidget);
      expect(find.text('Mark as solved'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Someone else\'s question here?'));
      await tester.pumpAndSettle();
      questions.answersByQuestion['q2'] = [];
      expect(find.text('Mark as solved'), findsNothing);
    });
  });
}
