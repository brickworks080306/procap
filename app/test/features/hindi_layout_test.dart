import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/companies/companies_repository.dart';
import 'package:procap/features/profile/city.dart';
import 'package:procap/features/groups/community_group.dart';
import 'package:procap/features/profile/profile_screen.dart';
import 'package:procap/features/profile/settings_screen.dart';

import '../support/fake_chat_repository.dart';
import '../support/fake_companies_repository.dart';
import '../support/fake_connections_repository.dart';
import '../support/fake_feed_repository.dart';
import '../support/fake_groups_repository.dart';
import '../support/fake_notifications_repository.dart';
import '../support/pump_app.dart';

/// Hindi text is often longer than English: every main screen must show it on a small phone without overflowing
/// (an overflow fails the test) and without English left over.
void main() {
  const hindi = <String, Object>{'language': 'hi'};
  const ravi = 'b0000000-0000-0000-0000-000000000002';

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(navButton(label));
    await tester.pumpAndSettle();
  }

  testWidgets('Home, a post and its comments in Hindi', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      savedSettings: hindi,
      feeds: FakeFeedRepository(posts: [samplePost(id: 'p1', body: 'नया प्रोजेक्ट #जयपुर', tags: ['जयपुर'], likeCount: 12, commentCount: 3)]),
      notifications: FakeNotificationsRepository(notifications: [sampleNotification(1, 'post_commented', subjectId: 'p1')]),
    );
    await openTab(tester, 'फ़ीड');

    expect(find.text('12 लाइक · 3 कमेंट'), findsOneWidget);

    // Up from under the floating menu.
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('कमेंट').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'कमेंट'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('सूचनाएँ'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi Meena ने आपकी पोस्ट पर कमेंट किया'), findsOneWidget);
  });

  testWidgets('Chat list, a chat and a new group in Hindi', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      savedSettings: hindi,
      chats: FakeChatRepository(chats: [sampleChat(preview: 'नमस्ते')])
        ..infos['chat-with-$ravi'] = const ChatInfo(members: [me, ChatMember(id: ravi, name: 'Ravi Meena')])
        ..messages['chat-with-$ravi'] = [sampleMessage(id: 'm1', body: 'प्लॉट अभी उपलब्ध है?')],
      connections: FakeConnectionsRepository(connections: [samplePerson(ravi, 'Ravi Meena')]),
    );
    await openTab(tester, 'चैट');
    expect(find.text('नया ग्रुप'), findsOneWidget);

    await tester.tap(find.text('Ravi Meena'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'मैसेज'), findsOneWidget);
    expect(find.text('आवाज़'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('नया ग्रुप'));
    await tester.pumpAndSettle();
    expect(find.text('ग्रुप बनाएँ'), findsWidgets);
  });

  testWidgets('Profile, my network, groups and privacy in Hindi', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      savedSettings: hindi,
      connections: FakeConnectionsRepository(requests: [samplePerson(ravi, 'Ravi Meena')], suggestions: [samplePerson('n1', 'Neha Jain')]),
      groups: FakeGroupsRepository()
        ..addGroup(const CommunityGroup(id: 'g1', name: 'जयपुर ब्रोकर', memberCount: 12), role: GroupRole.admin)
        ..threadsByGroup['g1'] = [sampleThread('t1', 'g1', 'प्लॉट के लिए सबसे अच्छा इलाका?', upvotes: 2, replies: 3)],
    );
    await openTab(tester, 'प्रोफ़ाइल');
    expect(find.byTooltip('मेरी प्रोफ़ाइल शेयर करें'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'सेटिंग'));
    await tester.pumpAndSettle();

    Future<void> openFromProfile(String text) async {
      await tester.scrollUntilVisible(find.text(text), 200,
          scrollable: find.descendant(of: find.byType(SettingsScreen), matching: find.byType(Scrollable)).first);
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await openFromProfile('मेरा नेटवर्क');
    expect(find.text('जिन्हें आप जानते होंगे'), findsOneWidget);
    expect(find.text('मंज़ूर करें'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await openFromProfile('ग्रुप');
    await tester.tap(find.text('जयपुर ब्रोकर').first);
    await tester.pumpAndSettle();
    expect(find.text('2 अपवोट'), findsOneWidget);
    expect(find.text('चर्चा शुरू करें'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await openFromProfile('प्राइवेसी की पसंद');
    await tester.scrollUntilVisible(find.text('मेरी प्रोफ़ाइल वेब पर दिखाएँ'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('मेरी प्रोफ़ाइल वेब पर दिखाएँ'), findsOneWidget);
  });

  testWidgets('Company requests, a company page, explore cities, the friends map and the portfolio in Hindi', (tester) async {
    usePhoneScreen(tester);
    final companies = FakeCompaniesRepository(
      companies: const [Company(id: 'c1', name: 'श्री होम्स', city: City.jaipur, about: 'जयपुर में प्लॉट और विला', followerCount: 12)],
      projects: {'c1': const [CompanyProject(id: 'p1', name: 'श्री एन्क्लेव', locality: 'अजमेर रोड')]},
      offers: {
        'c1': [CompanyOffer(id: 'o1', kind: OfferKind.incentive, title: 'दिवाली बोनस', startsOn: DateTime(2026, 11, 1), endsOn: DateTime(2026, 11, 30))],
      },
      contactRequests: const [ContactRequest(id: 'r1', companyName: 'श्री होम्स', message: 'हमारी सेल्स टीम से जुड़ें: हर प्लॉट पर 2%')],
    );
    await pumpProCapApp(tester, savedSettings: hindi, companies: companies);

    // Chat: requests from companies.
    await openTab(tester, 'चैट');
    await tester.tap(find.text('कंपनियों की रिक्वेस्ट'));
    await tester.pumpAndSettle();
    expect(find.text('हमारी सेल्स टीम से जुड़ें: हर प्लॉट पर 2%'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    // The chat list covers the tabs: Back again to the top bar.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Profile: the portfolio's add sheet.
    await openTab(tester, 'प्रोफ़ाइल');
    final profileList = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('उपलब्धियाँ'), 200, scrollable: profileList);
    await tester.tap(find.text('उपलब्धियाँ'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('पोर्टफ़ोलियो में जोड़ें'), 200, scrollable: profileList);
    // Centred, so the bottom tabs do not cover it.
    await Scrollable.ensureVisible(tester.element(find.text('पोर्टफ़ोलियो में जोड़ें')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('पोर्टफ़ोलियो में जोड़ें'));
    await tester.pumpAndSettle();
    expect(find.text('उपलब्धि'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // My network (in Settings): the city's companies, a company page, explore cities and the friends map.
    await tester.scrollUntilVisible(find.widgetWithText(OutlinedButton, 'सेटिंग'), -200, scrollable: profileList);
    await tester.tap(find.widgetWithText(OutlinedButton, 'सेटिंग'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('मेरा नेटवर्क'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('मेरा नेटवर्क'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('श्री होम्स'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('श्री होम्स'));
    await tester.pumpAndSettle();
    // Not hired by the company: the offer shows, locked, with Work with us next to Follow.
    expect(find.text('सिर्फ़ इस कंपनी के एसोसिएट के लिए'), findsOneWidget);
    expect(find.text('हमारे साथ काम करें'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('शहर देखें'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('शहर देखें'));
    await tester.pumpAndSettle();
    expect(find.text('प्रोजेक्ट'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('दोस्तों का मैप'));
    await tester.pumpAndSettle();
    // Location is off by default: the hint and the one button to turn it on.
    expect(find.text('मेरे कनेक्शन को मेरा इलाका दिखाएँ'), findsOneWidget);
  });
}
