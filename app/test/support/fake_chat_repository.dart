import 'package:flutter/foundation.dart';
import 'package:procap/features/chat/chat_message.dart';
import 'package:procap/features/chat/chat_repository.dart';
import 'package:procap/features/chat/group_invites.dart';
import 'package:procap/features/chat/chat_summary.dart';

import 'fake_auth_service.dart';

/// The reader, as a chat member.
const me = ChatMember(id: FakeAuthService.userId, name: 'Asha Sharma');

/// Chats in memory, for tests. [deliverLive] and [reconnect] play the server's live connection.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({List<ChatSummary>? chats}) : chats = chats ?? [];

  final List<ChatSummary> chats;

  /// Per conversation, newest first.
  final Map<String, List<ChatMessage>> messages = {};
  final Map<String, ChatInfo> infos = {};
  final List<ChatMessage> sent = [];
  final List<({String conversationId, DateTime upTo, bool shown})> seenMarks = [];
  int markAllDeliveredCalls = 0;
  int unreadChats = 0;
  final Map<String, ({void Function(ChatMessage) onMessage, void Function(ChatReceipt) onReceipt, VoidCallback onConnected})> _live = {};
  Object? sendError;
  Object? startError;

  /// Runs just before a send fails with [sendError]: plays the server having saved it anyway.
  void Function(ChatMessage message)? beforeSendFails;
  Object? fetchError;

  @override
  Future<int> unreadChatCount() async => unreadChats;

  @override
  Future<List<ChatSummary>> fetchChats({ChatSummary? after}) async {
    if (fetchError case final error?) throw error;
    final start = after == null ? 0 : chats.indexOf(after) + 1;
    return chats.skip(start).take(chatListPageSize).toList();
  }

  @override
  Future<String> startDirectChat(String otherPersonId) async {
    if (startError case final error?) throw error;
    final conversationId = 'chat-with-$otherPersonId';
    infos[conversationId] ??= ChatInfo(members: [me, ChatMember(id: otherPersonId, name: 'Ravi Meena')]);
    return conversationId;
  }

  @override
  Future<ChatInfo> fetchInfo(String conversationId) async => infos[conversationId] ?? const ChatInfo(members: [me]);

  @override
  Future<String> createGroup(String title, List<String> people) async {
    final conversationId = 'group-${infos.length}';
    infos[conversationId] = ChatInfo(
      groupTitle: title,
      members: [
        const ChatMember(id: FakeAuthService.userId, name: 'Asha Sharma', isAdmin: true),
        for (final id in people)
          if (!strangers.contains(id)) ChatMember(id: id, name: id),
      ],
    );
    invited[conversationId] = {...?invited[conversationId], ...people.where(strangers.contains)};
    return conversationId;
  }

  @override
  Future<void> addGroupMembers(String conversationId, List<String> people) async {
    final info = infos[conversationId]!;
    infos[conversationId] = ChatInfo(groupTitle: info.groupTitle, members: [
      ...info.members,
      for (final id in people)
        if (!strangers.contains(id)) ChatMember(id: id, name: id),
    ]);
    invited[conversationId] = {...?invited[conversationId], ...people.where(strangers.contains)};
  }

  /// People who are neither connections nor followers: the server invites them instead of adding them.
  final Set<String> strangers = {};

  /// Per group, the people asked to join who have not answered.
  final Map<String, Set<String>> invited = {};

  /// Invites waiting for the reader.
  List<GroupInvite> groupInvites = [];
  final List<String> joined = [];
  final List<String> declined = [];
  Object? answerError;

  @override
  Future<int> sentGroupInviteCount(String conversationId, List<String> people) async =>
      people.where((id) => invited[conversationId]?.contains(id) ?? false).length;

  @override
  Future<List<GroupInvite>> fetchGroupInvites({GroupInvite? after}) async {
    final start = after == null ? 0 : groupInvites.indexOf(after) + 1;
    return groupInvites.skip(start).take(groupInvitesPageSize).toList();
  }

  @override
  Future<void> acceptGroupInvite(String conversationId) async {
    if (answerError case final error?) throw error;
    joined.add(conversationId);
    groupInvites = [...groupInvites.where((invite) => invite.conversationId != conversationId)];
  }

  @override
  Future<void> declineGroupInvite(String conversationId) async {
    if (answerError case final error?) throw error;
    declined.add(conversationId);
    groupInvites = [...groupInvites.where((invite) => invite.conversationId != conversationId)];
  }

  @override
  Future<void> removeGroupMember(String conversationId, String personId) async {
    final info = infos[conversationId]!;
    infos[conversationId] = ChatInfo(groupTitle: info.groupTitle, members: info.members.where((member) => member.id != personId).toList());
  }

  @override
  Future<void> markSeen(String conversationId, DateTime upTo, {required bool shown}) async =>
      seenMarks.add((conversationId: conversationId, upTo: upTo, shown: shown));

  @override
  Future<void> markAllDelivered() async => markAllDeliveredCalls++;

  @override
  Future<ChatMessage> preparePhoto({required String conversationId, required String senderId, required Uint8List photo}) async {
    final id = 'photo-${sent.length}';
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      createdAt: DateTime.now().toUtc(),
      kind: MessageKind.photo,
      mediaPath: '$conversationId/$id.jpg',
      mediaWidth: 400,
      mediaHeight: 300,
      localMedia: photo,
      status: MessageStatus.sending,
    );
  }

  @override
  Future<ChatMessage> prepareVoice({
    required String conversationId,
    required String senderId,
    required String filePath,
    required Duration length,
  }) async {
    final id = 'voice-${sent.length}';
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      createdAt: DateTime.now().toUtc(),
      kind: MessageKind.voice,
      mediaPath: '$conversationId/$id.m4a',
      mediaDurationMs: length.inMilliseconds,
      localMedia: Uint8List(0),
      status: MessageStatus.sending,
    );
  }

  @override
  Future<ChatMessage?> fetchMessage(String conversationId, String messageId) async =>
      messages[conversationId]?.where((message) => message.id == messageId).firstOrNull;

  @override
  Future<String> mediaUrl(String path) async => 'https://media.example.test/$path';

  @override
  Future<List<ChatMessage>> fetchMessages(String conversationId, {ChatMessage? before}) async {
    if (fetchError case final error?) throw error;
    final all = messages[conversationId] ?? const [];
    final start = before == null ? 0 : all.indexWhere((message) => message.id == before.id) + 1;
    return all.skip(start).take(chatPageSize).toList();
  }

  @override
  Future<DateTime?> send(ChatMessage message) async {
    if (sendError case final error?) {
      beforeSendFails?.call(message);
      throw error;
    }
    if (sent.any((saved) => saved.id == message.id)) return null; // A retry: the server keeps one copy.
    final savedAt = DateTime.now().toUtc();
    sent.add(message);
    (messages[message.conversationId] ??= []).insert(0, message.copyWith(status: MessageStatus.sent, createdAt: savedAt));
    return savedAt;
  }

  @override
  VoidCallback openLiveChat(
    String conversationId, {
    required void Function(ChatMessage message) onMessage,
    required void Function(ChatReceipt receipt) onReceipt,
    required VoidCallback onConnected,
  }) {
    _live[conversationId] = (onMessage: onMessage, onReceipt: onReceipt, onConnected: onConnected);
    return () => _live.remove(conversationId);
  }

  bool isListening(String conversationId) => _live.containsKey(conversationId);

  /// A message arriving live; it is also saved, as the server saves before it broadcasts.
  void deliverLive(ChatMessage message) {
    (messages[message.conversationId] ??= []).insert(0, message);
    _live[message.conversationId]?.onMessage(message);
  }

  /// Someone's ticks changing, live.
  void deliverReceipt(String conversationId, ChatReceipt receipt) => _live[conversationId]?.onReceipt(receipt);

  /// The live connection coming back after being offline.
  void reconnect(String conversationId) => _live[conversationId]?.onConnected();
}

/// A message from [senderId] (the other person by default), [minutesAgo] minutes old.
ChatMessage sampleMessage({
  required String id,
  String conversationId = 'chat-with-b0000000-0000-0000-0000-000000000002',
  String body = 'Hello',
  String senderId = 'b0000000-0000-0000-0000-000000000002',
  int minutesAgo = 0,
}) =>
    ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      body: body,
      createdAt: DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)),
    );

/// A chat-list row with Ravi, whose last message was [preview]; with a [groupTitle], a group chat instead.
ChatSummary sampleChat({
  String conversationId = 'chat-with-b0000000-0000-0000-0000-000000000002',
  String otherName = 'Ravi Meena',
  String preview = 'Hello',
  bool mine = false,
  int minutesAgo = 0,
  MessageKind kind = MessageKind.text,
  bool unread = false,
  String? groupTitle,
}) =>
    ChatSummary(
      lastMessageKind: kind,
      unread: unread,
      groupTitle: groupTitle,
      conversationId: conversationId,
      otherPersonId: 'b0000000-0000-0000-0000-000000000002',
      otherName: otherName,
      otherPhotoPath: null,
      lastMessageAt: DateTime.now().toUtc().subtract(Duration(minutes: minutesAgo)),
      lastMessagePreview: preview,
      lastSenderId: mine ? FakeAuthService.userId : 'b0000000-0000-0000-0000-000000000002',
    );
