// Chat against the local Supabase, including its Realtime server: live delivery to members only.
@Tags(['api'])
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/random_uuid.dart';
import 'package:procap/features/chat/chat_message.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/feed/feed_repository.dart';
import 'package:procap/features/network/network_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'test_people.dart';

void main() {
  test('a message reaches the other member live, is saved once when retried, and shows in both chat lists', () async {
    final asha = await signUp('AshaChat');
    final ravi = await signUp('RaviChat');
    final ashaChats = ChatRepository(asha.client);
    final raviChats = ChatRepository(ravi.client);

    final conversationId = await ashaChats.startDirectChat(ravi.id);
    expect(await raviChats.startDirectChat(asha.id), conversationId);
    expect((await raviChats.fetchInfo(conversationId)).members.map((member) => member.name), unorderedEquals(['AshaChat', 'RaviChat']));

    final connected = Completer<void>();
    final live = <ChatMessage>[];
    final close = raviChats.openLiveChat(
      conversationId,
      onMessage: live.add,
      onReceipt: (_) {},
      onConnected: () => connected.isCompleted ? null : connected.complete(),
    );
    addTearDown(close);
    await connected.future.timeout(const Duration(seconds: 20));

    // Local Realtime stops its database connection when idle and misses messages while it starts again (the app
    // fetches those on reconnect). Send warm-up messages until one comes through, then check delivery properly.
    Future<ChatMessage?> waitForLive(String id, Duration limit) async {
      final deadline = DateTime.now().add(limit);
      while (DateTime.now().isBefore(deadline)) {
        final match = live.where((message) => message.id == id).firstOrNull;
        if (match != null) return match;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      return null;
    }

    for (var attempt = 0; attempt < 15; attempt++) {
      final warmUp = ChatMessage(id: randomUuid(), conversationId: conversationId, senderId: asha.id, body: 'warm-up', createdAt: DateTime.now());
      await ashaChats.send(warmUp);
      if (await waitForLive(warmUp.id, const Duration(seconds: 2)) != null) break;
    }

    final message = ChatMessage(
      id: randomUuid(),
      conversationId: conversationId,
      senderId: asha.id,
      body: 'Is plot 42 still available?',
      createdAt: DateTime.now().toUtc(),
    );
    await ashaChats.send(message);
    await ashaChats.send(message); // a retry after a dropped connection

    final delivered = await waitForLive(message.id, const Duration(seconds: 10));
    expect((delivered?.body, delivered?.senderId), (message.body, asha.id));
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(live.where((message) => message.body != 'warm-up'), hasLength(1), reason: 'the retry is not delivered again');
    final saved = await raviChats.fetchMessages(conversationId);
    expect(saved.where((saved) => saved.id == message.id), hasLength(1), reason: 'the retry is not saved again');
    expect((await raviChats.fetchChats()).single.lastMessagePreview, 'Is plot 42 still available?');
    expect((await ashaChats.fetchChats()).single.otherName, 'RaviChat');
  });

  test('someone outside a chat cannot join its live channel', () async {
    final asha = await signUp('AshaPrivate');
    final ravi = await signUp('RaviPrivate');
    final neha = await signUp('NehaOutsider');
    final conversationId = await ChatRepository(asha.client).startDirectChat(ravi.id);

    final outcome = Completer<RealtimeSubscribeStatus>();
    final channel = neha.client.channel('conversation:$conversationId', opts: const RealtimeChannelConfig(private: true));
    channel.subscribe((status, error) => outcome.isCompleted ? null : outcome.complete(status));
    addTearDown(() => neha.client.removeChannel(channel));

    expect(await outcome.future.timeout(const Duration(seconds: 20)), isNot(RealtimeSubscribeStatus.subscribed));
  });

  test('the sixth new chat with someone who is not a friend is refused with the message the app explains', () async {
    final asha = await signUp('AshaLimit');
    final others = [for (var i = 1; i <= 6; i++) await signUp('Stranger$i')];
    final chats = ChatRepository(asha.client);
    for (final other in others.take(5)) {
      await chats.startDirectChat(other.id);
    }
    await expectLater(
      chats.startDirectChat(others.last.id),
      throwsA(isA<PostgrestException>().having((error) => error.message, 'message', 'stranger_chat_limit')),
    );
  });

  test('a group made from friends chats, lists by its name, and records who has read', () async {
    final asha = await signUp('AshaGroup');
    final ravi = await signUp('RaviGroup');
    final neha = await signUp('NehaGroup');
    for (final other in [ravi, neha]) {
      await NetworkRepository(asha.client).follow(other.id);
      await NetworkRepository(other.client).follow(asha.id);
    }
    final ashaChats = ChatRepository(asha.client);
    final groupId = await ashaChats.createGroup('Jaipur plots team', [ravi.id, neha.id]);

    final message = ChatMessage(id: randomUuid(), conversationId: groupId, senderId: ravi.id, body: 'Site visit at 5', createdAt: DateTime.now());
    final savedAt = await ChatRepository(ravi.client).send(message);
    final nehaChats = ChatRepository(neha.client);
    expect((await nehaChats.fetchChats()).single.name, 'Jaipur plots team');
    await nehaChats.markSeen(groupId, savedAt!, shown: true);

    final info = await ashaChats.fetchInfo(groupId);
    expect(info.groupTitle, 'Jaipur plots team');
    expect(info.members.singleWhere((member) => member.id == asha.id).isAdmin, isTrue);
    expect(info.members.singleWhere((member) => member.id == neha.id).readUpTo, savedAt);
    await expectLater(
      ChatRepository(ravi.client).removeGroupMember(groupId, neha.id),
      throwsA(isA<PostgrestException>().having((error) => error.message, 'message', 'not_admin')),
    );
  });

  test('a shared post arrives as a post message with its note, and the other member can open the post', () async {
    final asha = await signUp('AshaSharePost');
    final ravi = await signUp('RaviSharePost');
    await FeedRepository(asha.client).createPost(userId: asha.id, body: 'Plot near the ring road');
    final post = (await FeedRepository(asha.client).fetchGridPage((authorId: asha.id, photos: false))).single;

    final ashaChats = ChatRepository(asha.client);
    final chatId = await ashaChats.startDirectChat(ravi.id);
    await ashaChats.send(ChatMessage(
      id: randomUuid(),
      conversationId: chatId,
      senderId: asha.id,
      kind: MessageKind.post,
      postId: post.id,
      body: 'Worth a visit',
      createdAt: DateTime.now(),
    ));

    final received = (await ChatRepository(ravi.client).fetchMessages(chatId)).single;
    expect((received.kind, received.postId, received.body), (MessageKind.post, post.id, 'Worth a visit'));
    expect((await FeedRepository(ravi.client).fetchPost(post.id))?.body, 'Plot near the ring road');
  });

  test('a photo message uploads to the chat\'s private folder; members can open it, others cannot', () async {
    final asha = await signUp('AshaPhoto');
    final ravi = await signUp('RaviPhoto');
    final neha = await signUp('NehaPhoto');
    final conversationId = await ChatRepository(asha.client).startDirectChat(ravi.id);
    final id = randomUuid();
    final photo = ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: asha.id,
      createdAt: DateTime.now(),
      kind: MessageKind.photo,
      mediaPath: '$conversationId/$id.jpg',
      mediaWidth: 4,
      mediaHeight: 3,
      localMedia: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
    );

    // Deleting test people does not remove their stored files (that is the purge job's work), so the test does.
    addTearDown(() => admin.storage.from('chat-media').remove([photo.mediaPath!]));
    await ChatRepository(asha.client).send(photo);
    await ChatRepository(asha.client).send(photo); // a retry: the upload and the row are each kept once

    final saved = (await ChatRepository(ravi.client).fetchMessages(conversationId)).single;
    expect((saved.kind, saved.mediaPath, saved.mediaWidth), (MessageKind.photo, photo.mediaPath, 4));
    expect(await ChatRepository(ravi.client).mediaUrl(photo.mediaPath!), contains('token='));
    expect((await ChatRepository(ravi.client).fetchChats()).single.lastMessageKind, MessageKind.photo);
    await expectLater(ChatRepository(neha.client).mediaUrl(photo.mediaPath!), throwsA(isA<StorageException>()));
  });
}
