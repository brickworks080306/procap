import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/moderation/report_reason.dart';
import 'package:procap/features/moderation/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_comments_repository.dart';
import '../../support/fake_feed_repository.dart';
import '../../support/fake_report_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Finder moreButton() => find.byTooltip('More');

  /// Someone else's post: More, then Report post in its menu (Not interested is the other choice).
  Future<void> openReport(WidgetTester tester) async {
    await tester.tap(moreButton());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report post'));
    await tester.pumpAndSettle();
  }

  testWidgets('reporting a post asks why, saves the report and thanks the person', (tester) async {
    usePhoneScreen(tester);
    final reports = FakeReportRepository();
    await pumpProCapApp(tester, reports: reports, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);

    await openReport(tester);
    expect(find.text('Report post'), findsOneWidget);
    await tester.tap(find.text('Fake or fraud'));
    await tester.pumpAndSettle();

    expect(reports.reports, [(ReportSubject.post, 'p1', ReportReason.scam)]);
    expect(find.text('Thanks. Our team will check it within 24 hours.'), findsOneWidget);
  });

  testWidgets('closing the report sheet reports nothing', (tester) async {
    usePhoneScreen(tester);
    final reports = FakeReportRepository();
    await pumpProCapApp(tester, reports: reports, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);

    await openReport(tester);
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();

    expect(reports.reports, isEmpty);
  });

  testWidgets('a report that cannot be sent says why', (tester) async {
    usePhoneScreen(tester);
    final reports = FakeReportRepository()..reportError = AuthRetryableFetchException(message: 'offline');
    await pumpProCapApp(tester, reports: reports, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);

    await openReport(tester);
    await tester.tap(find.text('Spam'));
    await tester.pumpAndSettle();

    expect(find.text('No internet. Check your connection and try again.'), findsOneWidget);
  });

  testWidgets('people cannot report their own post', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', authorId: FakeAuthService.userId)]));
    await openFeed(tester);

    // Your own post's menu offers Edit post instead (post_editing_test).
    await tester.tap(moreButton());
    await tester.pumpAndSettle();
    expect(find.text('Edit post'), findsOneWidget);
    expect(find.text('Why are you reporting this?'), findsNothing);
  });

  testWidgets('long-pressing someone else\'s comment reports it; your own comment cannot be reported', (tester) async {
    usePhoneScreen(tester);
    final reports = FakeReportRepository();
    final comments = FakeCommentsRepository()
      ..threads[(postId: 'p1', parentId: null)] = [
        sampleComment(id: 'c1', body: 'Call me for cheap plots'),
        sampleComment(id: 'c2', body: 'My own comment', authorId: FakeAuthService.userId),
      ];
    await pumpProCapApp(tester, reports: reports, comments: comments, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
    await openFeed(tester);
    await tester.tap(find.byTooltip('Comment').first);
    await tester.pumpAndSettle();

    await tester.longPress(find.text('My own comment'));
    await tester.pumpAndSettle();
    expect(find.text('Report comment'), findsNothing);

    await tester.longPress(find.text('Call me for cheap plots'));
    await tester.pumpAndSettle();
    expect(find.text('Report comment'), findsOneWidget);
    await tester.tap(find.text('Spam'));
    await tester.pumpAndSettle();

    expect(reports.reports, [(ReportSubject.comment, 'c1', ReportReason.spam)]);
  });

  testWidgets('posting too fast is explained, and the text is kept', (tester) async {
    usePhoneScreen(tester);
    final feeds = FakeFeedRepository()..createError = const PostgrestException(message: 'rate_limited', code: 'P0001');
    await pumpProCapApp(tester, feeds: feeds);
    await openFeed(tester);
    await openComposer(tester);

    await tester.enterText(find.byType(TextField), 'Plot for sale');
    await tester.pump();
    await tester.tap(find.text('Post'));
    await tester.pumpAndSettle();

    expect(find.text('You are posting too fast. Wait a little and try again.'), findsOneWidget);
    expect(find.text('Plot for sale'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the report sheet meets the guidelines in ${brightness.name} mode', (tester) async {
      usePhoneScreen(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(tester, feeds: FakeFeedRepository(posts: [samplePost(id: 'p1')]));
      await openFeed(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await openReport(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
