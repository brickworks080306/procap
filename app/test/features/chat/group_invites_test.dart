import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/chat/chat_screen.dart';
import 'package:procap/features/chat/group_invites.dart';
import 'package:procap/features/search/search_repository.dart';

import '../../support/fake_chat_repository.dart';
import '../../support/fake_connections_repository.dart';
import '../../support/fake_notifications_repository.dart';
import '../../support/fake_search_repository.dart';
import '../../support/pump_app.dart';

void main() {
  const ravi = 'b0000000-0000-0000-0000-000000000002';
  const stranger = 'b0000000-0000-0000-0000-000000000009';

  GroupInvite invite(String id, String title) =>
      GroupInvite(conversationId: id, title: title, inviterName: 'Neha Jain', createdAt: DateTime.utc(2026, 12, 30));

  Future<void> openNewGroup(WidgetTester tester) async {
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New group'));
    await tester.pumpAndSettle();
  }

  testWidgets('a person found by name is asked to join, while a connection is added at once', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository()..strangers.add(stranger);
    final search = FakeSearchRepository(hits: const [
      SearchHit(kind: SearchKind.person, id: stranger, title: 'Karan Mehta', detail: 'Broker, Malviya Nagar'),
      SearchHit(kind: SearchKind.company, id: 'co1', title: 'Karan Builders'),
    ]);
    await pumpProCapApp(tester,
        chats: chats, search: search, connections: FakeConnectionsRepository(connections: [samplePerson(ravi, 'Ravi Meena')]));
    await openNewGroup(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Group name'), 'Jaipur brokers');
    await tester.tap(find.text('Ravi Meena'));
    await tester.enterText(find.widgetWithText(TextField, 'Search anyone by name'), 'Karan');
    await tester.pumpAndSettle();
    expect(find.text('Karan Builders'), findsNothing, reason: 'only people can be put in a group');
    await tester.tap(find.text('Karan Mehta'));
    await tester.enterText(find.widgetWithText(TextField, 'Search anyone by name'), '');
    await tester.pumpAndSettle();
    expect(find.text('Karan Mehta'), findsOneWidget, reason: 'someone ticked from search stays on the list');
    await tester.tap(find.text('Create group'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsOneWidget);
    final groupId = chats.infos.keys.single;
    expect(chats.infos[groupId]!.members.map((member) => member.id), contains(ravi));
    expect(chats.invited[groupId], {stranger});
    expect(find.text('Request to join sent to 1 person'), findsOneWidget);
  });

  testWidgets('group invites wait at the top of Chats; Join opens the group and Decline takes it away', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository()..groupInvites = [invite('g1', 'Jaipur brokers'), invite('g2', 'Plot sellers')];
    await pumpProCapApp(tester, chats: chats);
    await tester.tap(navButton('Chat'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Group invites'));
    await tester.pumpAndSettle();
    expect(find.text('Neha Jain invited you'), findsNWidgets(2));

    await tester.tap(find.text('Decline').last);
    await tester.pumpAndSettle();
    expect(chats.declined, ['g2']);
    expect(find.text('Plot sellers'), findsNothing);
    expect(find.text('Invite declined'), findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(chats.joined, ['g1']);
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('a group invite notification has Join and Decline while the invite waits', (tester) async {
    usePhoneScreen(tester);
    final chats = FakeChatRepository()..groupInvites = [invite('g1', 'Jaipur brokers')];
    await pumpProCapApp(
      tester,
      chats: chats,
      notifications: FakeNotificationsRepository(notifications: [
        sampleNotification(1, 'group_invite', subjectId: 'g1'),
        sampleNotification(2, 'group_invite', subjectId: 'g-answered', minutesAgo: 60),
      ]),
    );
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Ravi Meena invited you to a group'), findsNWidgets(2));
    expect(find.text('Join'), findsOneWidget, reason: 'an invite already answered has no buttons');
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(chats.joined, ['g1']);
  });
}
