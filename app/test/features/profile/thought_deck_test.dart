import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/pump_app.dart';

/// Your thoughts on your profile, as a stack of cards: newest on top, swipe down for older, or read them as a list.
void main() {
  const me = FakeAuthService.userId;

  Future<void> openThoughts(WidgetTester tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      feeds: FakeFeedRepository(posts: [
        samplePost(
          id: 't1',
          authorId: me,
          minutesAgo: 10,
          tags: ['pricing'],
          likeCount: 4,
          body: 'Buyers ask about the view first. Check the usable area before anything else.',
        ),
        samplePost(id: 't2', authorId: me, minutesAgo: 600, body: 'Ready flats in Vaishali are running out'),
        samplePost(id: 't3', authorId: me, minutesAgo: 900, body: 'Never close without the society NOC'),
      ]),
    );
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thoughts').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -350));
    await tester.pumpAndSettle();
  }

  Finder topCard() => find.byWidgetPredicate((widget) => widget is ExcludeSemantics && !widget.excluding);

  testWidgets('the newest thought is on top: its tag, first sentence as headline, the rest under it', (tester) async {
    await openThoughts(tester);

    expect(find.textContaining('3 thoughts · latest'), findsOneWidget);
    final top = topCard();
    expect(find.descendant(of: top, matching: find.text('#pricing')), findsOneWidget);
    expect(find.descendant(of: top, matching: find.text('Buyers ask about the view first.')), findsOneWidget);
    expect(find.descendant(of: top, matching: find.text('Check the usable area before anything else.')), findsOneWidget);
    expect(find.descendant(of: top, matching: find.text('4 likes · 0 comments')), findsNothing, reason: 'the card is the thought alone, as the design');
    expect(find.textContaining('Swipe down for older thoughts · 1 of 3'), findsOneWidget);
  });

  testWidgets('swiping the card down shows older thoughts, up shows newer, and the last says it is the oldest', (tester) async {
    await openThoughts(tester);

    await tester.drag(topCard(), const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(find.descendant(of: topCard(), matching: find.text('Ready flats in Vaishali are running out')), findsOneWidget);
    expect(find.textContaining('Down for older, up for newer · 2 of 3'), findsOneWidget);

    await tester.drag(topCard(), const Offset(0, 150));
    await tester.pumpAndSettle();
    expect(find.textContaining('This is your oldest thought · 3 of 3'), findsOneWidget);

    await tester.drag(topCard(), const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 of 3'), findsOneWidget);

    await tester.drag(topCard(), const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 of 3'), findsOneWidget, reason: 'a small pull springs back');
  });

  testWidgets('Older and Newer buttons move through the thoughts too', (tester) async {
    await openThoughts(tester);
    final older = find.widgetWithText(OutlinedButton, 'Older thought');
    final newer = find.widgetWithText(OutlinedButton, 'Newer thought');
    bool enabled(Finder button) => tester.widget<OutlinedButton>(button).enabled;
    expect(enabled(newer), isFalse, reason: 'already the newest');

    for (var step = 0; step < 2; step++) {
      await tester.ensureVisible(older);
      await tester.pumpAndSettle();
      await tester.tap(older);
      await tester.pumpAndSettle();
    }
    expect(find.descendant(of: topCard(), matching: find.text('Never close without the society NOC')), findsOneWidget);
    expect(enabled(older), isFalse, reason: 'the oldest');

    await tester.tap(newer);
    await tester.pumpAndSettle();
    expect(find.textContaining('2 of 3'), findsOneWidget);
  });

  testWidgets('it always looks like a stack: blank cards fill in behind when few thoughts are left', (tester) async {
    await openThoughts(tester);
    Finder blank() => find.byWidgetPredicate((widget) => widget.runtimeType.toString() == '_BlankCard');
    expect(blank(), findsNothing, reason: 'three thoughts fill the stack');

    await tester.fling(topCard(), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
    expect(blank(), findsOneWidget, reason: 'one thought left behind the top one');

    await tester.fling(topCard(), const Offset(0, 300), 1500);
    await tester.pumpAndSettle();
    expect(blank(), findsNWidgets(2), reason: 'the oldest thought still sits on a stack');
  });

  testWidgets('List shows every thought; tapping one goes back to the cards at it', (tester) async {
    await openThoughts(tester);

    await tester.tap(find.byTooltip('List'));
    await tester.pumpAndSettle();
    expect(find.text('Never close without the society NOC'), findsOneWidget);
    expect(find.textContaining('of 3'), findsNothing);

    await tester.tap(find.text('Never close without the society NOC'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 of 3'), findsOneWidget);
    expect(find.byTooltip('Cards'), findsNothing);
  });

  testWidgets('Create new opens the post writer', (tester) async {
    await openThoughts(tester);
    await tester.ensureVisible(find.text('Create new'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create new'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('the thoughts deck meets the guidelines in light mode', (tester) async {
    await openThoughts(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });
}
