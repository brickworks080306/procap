import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:procap/features/profile/city.dart';
import 'package:procap/features/profile/profile.dart';

import '../support/fake_auth_service.dart';
import '../support/fake_chat_repository.dart';
import '../support/fake_consent_repository.dart';
import '../support/fake_feed_repository.dart';
import '../support/fake_profile_repository.dart';
import '../support/pump_app.dart';

/// Hindi text runs longer than English. Each screen opens in Hindi on a small, low-cost Android phone (320 × 640)
/// and a common one (360 × 740); a widget that overflows makes its test fail.
const _screens = [Size(320, 640), Size(360, 740)];

const _hindi = {'language': 'hi'};
const _ravi = 'b0000000-0000-0000-0000-000000000002';

final _posts = [
  samplePost(
    id: 'p1',
    body: 'श्री राम नगर एक्सटेंशन में दो कॉर्नर प्लॉट बचे हैं, JDA अप्रूव्ड, 200 गज। इस हफ़्ते किसी भी दिन साइट विज़िट।',
    authorName: 'रवि मीणा शर्मा जयपुरवाले एसोसिएट्स',
    authorHeadline: 'रेज़िडेंशियल ब्रोकर · जयपुर वेस्ट · वैशाली नगर · मानसरोवर',
    likeCount: 1200,
    commentCount: 340,
    photoCount: 3,
  ),
  samplePost(id: 'p2', body: 'Site visit Sunday', authorId: FakeAuthService.userId, authorName: 'आशा शर्मा'),
];

FakeChatRepository _chats() => FakeChatRepository(
  chats: [
    sampleChat(otherName: 'रवि मीणा शर्मा जयपुरवाले एसोसिएट्स', preview: 'क्या कॉर्नर प्लॉट अभी भी उपलब्ध है?', unread: true),
    sampleChat(conversationId: 'g1', groupTitle: 'जयपुर वेस्ट ब्रोकर्स', preview: '5 बजे मीटिंग', minutesAgo: 90),
  ],
);

FakeProfileRepository _profiles() {
  final profiles = FakeProfileRepository(profileExists: true);
  profiles.profiles[_ravi] = const Profile(
    id: _ravi,
    fullName: 'रवि मीणा शर्मा जयपुरवाले एसोसिएट्स',
    city: City.jaipur,
    companyName: 'श्री होम्स एंड डेवलपर्स प्राइवेट लिमिटेड',
  );
  return profiles;
}

enum _Start { signedIn, signedOut, needsConsent }

void _fitsInHindi(String address, {_Start start = _Start.signedIn}) {
  for (final size in _screens) {
    testWidgets('$address fits in Hindi at ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpProCapApp(
        tester,
        savedSettings: _hindi,
        auth: start == _Start.signedOut ? FakeAuthService() : null,
        consents: start == _Start.needsConsent ? FakeConsentRepository() : null,
        profiles: start == _Start.needsConsent ? FakeProfileRepository() : _profiles(),
        feeds: FakeFeedRepository(posts: _posts),
        chats: _chats(),
      );
      if (start == _Start.signedIn) GoRouter.of(tester.element(find.byType(Scaffold).first)).go(address);
      if (start == _Start.signedOut && address != '/login') {
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(address);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

void main() {
  for (final page in ['/login', '/login/forgot', '/login/phone', '/signup']) {
    _fitsInHindi(page, start: _Start.signedOut);
  }
  _fitsInHindi('the consent screen', start: _Start.needsConsent);
  for (final page in [
    '/home',
    '/home/notifications',
    '/home/notifications/follow-requests',
    '/home/new-post',
    '/home/questions/new',
    '/explore',
    '/tours',
    '/chat',
    '/chats/chat-with-$_ravi',
    '/chats/new-group',
    '/chats/company-requests',
    '/people/$_ravi',
    '/profile',
    for (final sub in [
      'edit',
      'settings',
      'saved',
      'archive',
      'boosts',
      'appearance',
      'username',
      'password',
      'email',
      'privacy',
      'insights',
      'verify',
      'business',
      'network',
      'explore',
      'search',
      'friends-map',
      'friends-map/hidden',
      'delete-account',
      'notifications',
      'groups',
      'groups/new',
      'courses',
      'courses/all',
    ])
      '/profile/$sub',
  ]) {
    _fitsInHindi(page);
  }
}
