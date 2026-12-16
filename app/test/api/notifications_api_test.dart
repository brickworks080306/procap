// Notifications through the app's repository against the local Supabase.
@Tags(['api'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/feed/feed_repository.dart';
import 'package:procap/features/notifications/app_notification.dart';
import 'package:procap/features/notifications/notifications_repository.dart';

import 'test_people.dart';

void main() {
  test('a like notifies the author with the liker\'s name; reading clears the badge; a switch saves twice', () async {
    final asha = await signUp('AshaNotify');
    final ravi = await signUp('RaviNotify');
    await FeedRepository(asha.client).createPost(userId: asha.id, body: 'Plots near Ajmer Road');
    final post = (await FeedRepository(ravi.client).fetchPage()).firstWhere((post) => post.authorId == asha.id);
    await FeedRepository(ravi.client).like(post.id);

    final notifications = NotificationsRepository(asha.client);
    final liked = (await notifications.fetchPage()).single;
    expect((liked.kind, liked.actorName, liked.subjectId), (NotificationKind.postLiked, 'RaviNotify', post.id));
    expect(await notifications.unreadCount(), 1);
    await notifications.markAllRead();
    expect(await notifications.unreadCount(), 0);

    await notifications.setEnabled(NotificationKind.postLiked.code, false);
    await notifications.setEnabled(NotificationKind.postLiked.code, true);
    expect(await notifications.settings(), {'post_liked': true});
  });
}
