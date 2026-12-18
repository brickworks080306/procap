import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_auth_service.dart';
import '../support/fake_feed_repository.dart';
import '../support/pump_app.dart';

/// Phone, tablet, computer and a phone on its side. A widget that overflows at any of them makes its test fail.
const _screens = [Size(375, 812), Size(768, 1024), Size(1440, 900), Size(812, 375)];

final _posts = [
  samplePost(
    id: 'p1',
    body: 'Two corner plots left in Shri Ram Nagar extension, JDA approved, 200 sq yd each. Site visit any day this '
        'week, call or message for the layout plan and the price list.',
    authorName: 'Ravi Meena Sharma Jaipurwale Associates',
    authorHeadline: 'Residential broker · Jaipur West · Vaishali Nagar · Mansarovar',
    likeCount: 1200,
    commentCount: 340,
    photoCount: 3,
  ),
  samplePost(id: 'p2', body: 'New 2 BHK project in Vaishali Nagar', authorName: 'Neha Jain', minutesAgo: 120),
];

void _atEverySize(String screen, Future<void> Function(WidgetTester tester) open, {bool signedIn = true}) {
  for (final size in _screens) {
    testWidgets('$screen fits at ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpProCapApp(tester, auth: signedIn ? null : FakeAuthService(), feeds: FakeFeedRepository(posts: _posts));
      await open(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _scrollTo(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(find.text(text), 100, scrollable: find.byType(Scrollable).first);

void main() {
  _atEverySize('log in', (tester) async {}, signedIn: false);
  _atEverySize('sign up', (tester) async {
    await _scrollTo(tester, 'Create new account');
    await tester.tap(find.text('Create new account'));
  }, signedIn: false);
  _atEverySize('the Feed', (tester) async {});
  _atEverySize('comments', (tester) async => tester.tap(find.byTooltip('Comment').first));
  _atEverySize('a post\'s menu', (tester) async => tester.tap(find.byTooltip('More').first));
  _atEverySize('the Create menu', (tester) async {
    final inSideMenu = find.descendant(of: find.byType(NavigationRail), matching: find.text('Create'));
    await tester.tap(inSideMenu.evaluate().isEmpty ? find.byTooltip('Create') : inSideMenu);
  });
}
