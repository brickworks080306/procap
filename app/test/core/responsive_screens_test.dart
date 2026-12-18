import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../support/fake_auth_service.dart';
import '../support/fake_chat_repository.dart';
import '../support/fake_feed_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/pump_app.dart';

/// Phone, tablet, computer and a phone on its side. A widget that overflows at any of them makes its test fail.
const _screens = [Size(375, 812), Size(768, 1024), Size(1440, 900), Size(812, 375)];

final _posts = [
  samplePost(
    id: 'p1',
    body:
        'Two corner plots left in Shri Ram Nagar extension, JDA approved, 200 sq yd each. Site visit any day this '
        'week, call or message for the layout plan and the price list.',
    authorName: 'Ravi Meena Sharma Jaipurwale Associates',
    authorHeadline: 'Residential broker · Jaipur West · Vaishali Nagar · Mansarovar',
    likeCount: 1200,
    commentCount: 340,
    photoCount: 3,
  ),
  samplePost(id: 'p2', body: 'New 2 BHK project in Vaishali Nagar', authorName: 'Neha Jain', minutesAgo: 120),
  samplePost(
    id: 'p3',
    body: 'Site visit Sunday',
    authorId: FakeAuthService.userId,
    authorName: 'Asha Sharma',
    photoCount: 1,
  ),
];

const _ravi = 'b0000000-0000-0000-0000-000000000002';

FakeChatRepository _chats() {
  final chats = FakeChatRepository(
    chats: [
      sampleChat(
        otherName: 'Ravi Meena Sharma Jaipurwale Associates',
        preview: 'Is the corner plot in Shri Ram Nagar still available? My client can visit on Sunday morning.',
        unread: true,
      ),
      sampleChat(conversationId: 'g1', groupTitle: 'Jaipur West brokers', preview: 'Meeting at 5', minutesAgo: 90),
    ],
  );
  chats.messages['chat-with-$_ravi'] = [
    sampleMessage(
      id: 'm2',
      body: 'Yes, still available. Price list attached soon. Site visit any day this week, call me before you come.',
      senderId: FakeAuthService.userId,
    ),
    sampleMessage(id: 'm1', body: 'Is the corner plot in Shri Ram Nagar still available?', minutesAgo: 5),
  ];
  return chats;
}

FakeProfileRepository _profiles() {
  final profiles = FakeProfileRepository(profileExists: true);
  profiles.profiles[_ravi] = const Profile(
    id: _ravi,
    fullName: 'Ravi Meena Sharma Jaipurwale Associates',
    city: City.jaipur,
    companyName: 'Shree Homes and Developers Private Limited',
  );
  return profiles;
}

void _atEverySize(String screen, Future<void> Function(WidgetTester tester) open, {bool signedIn = true}) {
  for (final size in _screens) {
    testWidgets('$screen fits at ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpProCapApp(
        tester,
        auth: signedIn ? null : FakeAuthService(),
        feeds: FakeFeedRepository(posts: _posts),
        chats: _chats(),
        profiles: _profiles(),
      );
      await open(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _scrollTo(WidgetTester tester, String text) =>
    tester.scrollUntilVisible(find.text(text), 100, scrollable: find.byType(Scrollable).first);

// The page's own list: on wide screens the side menu is the first vertical Scrollable, so take the last.
final _page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;

Future<void> _openTab(WidgetTester tester, String tab) async {
  final inSideMenu = find.descendant(of: find.byType(NavigationRail), matching: find.text(tab));
  await tester.tap(inSideMenu.evaluate().isEmpty ? find.byTooltip(tab) : inSideMenu);
}

Future<void> _openFromProfile(WidgetTester tester, String button) async {
  await tester.tap(find.byTooltip('Profile'));
  await tester.pumpAndSettle();
  final page = find.ancestor(of: find.text('Add a story'), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(find.text(button), 100, scrollable: page);
  await tester.tap(find.text(button).first);
}

Future<void> _openRavi(WidgetTester tester) async {
  final ravi = find.text('Ravi Meena Sharma Jaipurwale Associates');
  await tester.scrollUntilVisible(ravi, 100, scrollable: _page);
  await tester.tap(ravi.first);
}

void main() {
  _atEverySize('log in', (tester) async {}, signedIn: false);
  _atEverySize('sign up', (tester) async {
    await _scrollTo(tester, 'Create new account');
    await tester.tap(find.text('Create new account'));
  }, signedIn: false);
  _atEverySize('forgot password', (tester) async {
    await _scrollTo(tester, 'Forgot password?');
    await tester.tap(find.text('Forgot password?'));
  }, signedIn: false);
  _atEverySize('the Feed', (tester) async {});
  _atEverySize('comments', (tester) async => tester.tap(find.byTooltip('Comment').first));
  _atEverySize('a post\'s menu', (tester) async => tester.tap(find.byTooltip('More').first));
  _atEverySize('the Create menu', (tester) async {
    final inSideMenu = find.descendant(of: find.byType(NavigationRail), matching: find.text('Create'));
    await tester.tap(inSideMenu.evaluate().isEmpty ? find.byTooltip('Create') : inSideMenu);
  });
  _atEverySize('your profile', (tester) async => tester.tap(find.byTooltip('Profile')));
  _atEverySize('a person\'s profile', _openRavi);
  _atEverySize('the chat list', (tester) async => tester.tap(find.byTooltip('Messages')));
  _atEverySize('a conversation', (tester) async {
    await tester.tap(find.byTooltip('Messages'));
    await tester.pumpAndSettle();
    await _openRavi(tester);
  });
  _atEverySize('Explore', (tester) async => _openTab(tester, 'Explore'));
  _atEverySize('Q&A', (tester) async {
    await _openTab(tester, 'Explore');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Q&A').first);
  });
  _atEverySize('Tours', (tester) async => _openTab(tester, 'Tours'));
  _atEverySize('Games', (tester) async => _openTab(tester, 'Games'));
  _atEverySize('Notifications', (tester) async => tester.tap(find.byTooltip('Notifications')));
  _atEverySize('Search', (tester) async => tester.tap(find.byTooltip('Search')));
  _atEverySize('Settings', (tester) async => _openFromProfile(tester, 'Settings'));
  _atEverySize('Insights', (tester) async => _openFromProfile(tester, 'Insights'));
  // Pages reached from Settings and Profile, opened by address. Not awaited: push finishes only when the page closes.
  for (final page in [
    'business',
    'groups',
    'network',
    'friends-map',
    'verify',
    'levels',
    'boosts',
    'saved',
    'privacy',
    'appearance',
    'username',
    'password',
    'edit',
  ]) {
    _atEverySize('/profile/$page', (tester) async {
      GoRouter.of(tester.element(find.byType(Scaffold).first)).push('/profile/$page');
    });
  }
  _atEverySize('the Add a story menu', (tester) async {
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a story'));
  });
}
