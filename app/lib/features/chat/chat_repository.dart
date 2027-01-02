import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/photo_compress.dart';
import '../../core/random_uuid.dart';
import '../../core/upload_once.dart';
import 'chat_message.dart';
import 'group_invites.dart';
import 'chat_summary.dart';
import '../../core/time_cursor.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) => ChatRepository(Supabase.instance.client));

/// Messages per page, and how many of a chat's latest messages are kept on the phone.
const chatPageSize = 50;

/// Chats per page of the chat list; matches my_chats() in the database.
const chatListPageSize = 20;

/// Group invites per page; the server's my_group_invites returns this many.
const groupInvitesPageSize = 20;

/// Someone in a chat, with how far their phone has received and shown its messages (for the ticks).
class ChatMember {
  const ChatMember({
    required this.id,
    required this.name,
    this.photoPath,
    this.verified = false,
    this.isAdmin = false,
    this.deliveredUpTo,
    this.readUpTo,
  });

  final String id;
  final String name;
  final String? photoPath;
  final bool verified;
  final bool isAdmin;
  final DateTime? deliveredUpTo;
  final DateTime? readUpTo;
}

/// A chat's name and members: for its title, the sender names in a group, and the ticks.
class ChatInfo {
  const ChatInfo({this.groupTitle, required this.members});

  /// Set for groups.
  final String? groupTitle;

  /// Everyone in the chat whose account still exists, the reader included.
  final List<ChatMember> members;

  bool get isGroup => groupTitle != null;
}

/// A live change to someone's ticks.
typedef ChatReceipt = ({String userId, DateTime? deliveredUpTo, DateTime? readUpTo});

/// Chats and messages. Messages are saved through the database, which then pushes them live to the chat's private
/// Realtime channel; the app only listens on that channel.
class ChatRepository {
  ChatRepository(this._client);

  final SupabaseClient _client;

  /// The reader's chats with messages, newest first, [chatListPageSize] at a time, continuing after [after].
  Future<List<ChatSummary>> fetchChats({ChatSummary? after}) async {
    final rows = await _client.rpc<List<dynamic>>('my_chats', params: {
      if (after != null) 'before_at': after.lastMessageAt.toUtc().toIso8601String(),
      if (after != null) 'before_id': after.conversationId,
    });
    return [for (final row in rows) ChatSummary.fromRow(row as Map<String, dynamic>)];
  }

  /// Opens the direct chat with [otherPersonId], creating it the first time. Returns its id.
  Future<String> startDirectChat(String otherPersonId) =>
      _client.rpc<String>('start_direct_conversation', params: {'other_person': otherPersonId});

  /// The chat's name (groups) and its members.
  Future<ChatInfo> fetchInfo(String conversationId) async {
    final row = await _client
        .from('conversations')
        .select('kind, title, members:conversation_members(user_id, role, delivered_up_to, read_up_to, '
            'profile:profiles!conversation_members_user_id_fkey!inner(full_name, avatar_path, verified))')
        .eq('id', conversationId)
        .single();
    return ChatInfo(
      groupTitle: row['kind'] == 'group' ? row['title'] as String? : null,
      members: [
        for (final member in (row['members'] as List<dynamic>).cast<Map<String, dynamic>>())
          ChatMember(
            id: member['user_id'] as String,
            name: (member['profile'] as Map<String, dynamic>)['full_name'] as String,
            photoPath: (member['profile'] as Map<String, dynamic>)['avatar_path'] as String?,
            verified: (member['profile'] as Map<String, dynamic>)['verified'] as bool,
            isAdmin: member['role'] == 'admin',
            deliveredUpTo: _time(member['delivered_up_to']),
            readUpTo: _time(member['read_up_to']),
          ),
      ],
    );
  }

  /// Creates a group with the reader as admin. Of [people], those who follow the reader join at once; anyone else
  /// is asked to join (see [sentGroupInviteCount]). Returns its id.
  Future<String> createGroup(String title, List<String> people) =>
      _client.rpc<String>('create_group', params: {'title': title, 'people': people});

  /// How many of [people] were asked to join the group rather than put in it, and have not answered yet.
  Future<int> sentGroupInviteCount(String conversationId, List<String> people) async => (await _client
          .from('group_invites')
          .select('invitee_id')
          .eq('conversation_id', conversationId)
          .inFilter('invitee_id', people)
          .count(CountOption.exact))
      .count;

  /// Group invites waiting for the reader, newest first, [groupInvitesPageSize] at a time, continuing after [after].
  Future<List<GroupInvite>> fetchGroupInvites({GroupInvite? after}) async {
    final rows = await _client.rpc<List<dynamic>>('my_group_invites', params: {
      if (after != null) 'before_at': after.createdAt.toUtc().toIso8601String(),
      if (after != null) 'before_id': after.conversationId,
    });
    return [for (final row in rows) GroupInvite.fromRow(row as Map<String, dynamic>)];
  }

  /// The reader joins the group they were invited to.
  Future<void> acceptGroupInvite(String conversationId) =>
      _client.rpc<void>('accept_group_invite', params: {'conversation': conversationId});

  Future<void> declineGroupInvite(String conversationId) =>
      _client.rpc<void>('decline_group_invite', params: {'conversation': conversationId});

  /// Admins only: adds people to the group the same way as [createGroup].
  Future<void> addGroupMembers(String conversationId, List<String> people) =>
      _client.rpc<void>('add_group_members', params: {'conversation': conversationId, 'people': people});

  /// Admins remove someone; anyone can remove themselves (leave).
  Future<void> removeGroupMember(String conversationId, String personId) =>
      _client.rpc<void>('remove_group_member', params: {'conversation': conversationId, 'person': personId});

  /// The phone has received the chat's messages up to [upTo] and, with [shown], put them on screen.
  Future<void> markSeen(String conversationId, DateTime upTo, {required bool shown}) => _client.rpc<void>(
        'mark_chat_seen',
        params: {'conversation': conversationId, 'up_to': upTo.toUtc().toIso8601String(), 'shown': shown},
      );

  /// Every chat's messages so far have reached the phone (called when the chat list loads).
  /// How many chats have a message the reader has not read yet, up to 99: the top bar's Messages badge.
  Future<int> unreadChatCount() => _client.rpc<int>('unread_chat_count');

  Future<void> markAllDelivered() => _client.rpc<void>('mark_chats_delivered');

  /// The chat's messages, newest first, [chatPageSize] at a time, older than [before].
  Future<List<ChatMessage>> fetchMessages(String conversationId, {ChatMessage? before}) async {
    final query = _client.from('messages').select(ChatMessage.columns).eq('conversation_id', conversationId);
    final rows = await query.pageByTime(afterTime: before?.createdAt, afterId: before?.id, limit: chatPageSize);
    return rows.map(ChatMessage.fromRow).toList();
  }

  /// The saved copy of one message (its newest, should an old id ever be reused), or null.
  Future<ChatMessage?> fetchMessage(String conversationId, String messageId) async {
    final row = await _client
        .from('messages')
        .select(ChatMessage.columns)
        .eq('conversation_id', conversationId)
        .eq('id', messageId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : ChatMessage.fromRow(row);
  }

  /// Saves the message (after uploading its photo or voice note, if any) and returns the server's time for it.
  /// Sending the same message again (a retry) is safe: the server keeps one copy and returns null for the repeat.
  Future<DateTime?> send(ChatMessage message) async {
    if (message.localMedia case final media? when message.mediaPath != null) {
      await uploadOnce(_client.storage.from('chat-media'), message.mediaPath!, media, message.kind == MessageKind.photo ? 'image/jpeg' : 'audio/mp4');
    }
    final rows = await _client.from('messages').insert({
      'id': message.id,
      'conversation_id': message.conversationId,
      'body': message.body,
      'kind': message.kind.name,
      'media_path': message.mediaPath,
      'media_width': message.mediaWidth,
      'media_height': message.mediaHeight,
      'media_duration_ms': message.mediaDurationMs,
      'post_id': message.postId,
      'story_id': message.storyId,
    }).select('created_at');
    return rows.isEmpty ? null : DateTime.parse(rows.single['created_at'] as String);
  }

  /// A photo message ready to send: compressed like WhatsApp (shorter side 1280), its hidden details removed.
  Future<ChatMessage> preparePhoto({required String conversationId, required String senderId, required Uint8List photo}) async {
    final compressed = await compressPhoto(photo, maxSide: 1280, quality: 75);
    final id = randomUuid();
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      createdAt: DateTime.now().toUtc(),
      kind: MessageKind.photo,
      mediaPath: '$conversationId/$id.jpg',
      mediaWidth: compressed.width,
      mediaHeight: compressed.height,
      localMedia: compressed.bytes,
      status: MessageStatus.sending,
    );
  }

  /// A voice note ready to send, from the recording at [filePath].
  Future<ChatMessage> prepareVoice({
    required String conversationId,
    required String senderId,
    required String filePath,
    required Duration length,
  }) async {
    final id = randomUuid();
    return ChatMessage(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      createdAt: DateTime.now().toUtc(),
      kind: MessageKind.voice,
      mediaPath: '$conversationId/$id.m4a',
      mediaDurationMs: length.inMilliseconds,
      localMedia: await File(filePath).readAsBytes(),
      status: MessageStatus.sending,
    );
  }

  /// A link to a chat file that works for an hour (the bucket is private).
  Future<String> mediaUrl(String path) => _client.storage.from('chat-media').createSignedUrl(path, 3600);

  /// Listens to the chat live: [onMessage] for each new message, [onReceipt] when someone's ticks change, [onConnected] each time the connection starts or
  /// comes back (fetch what was missed then). Returns a function that stops listening.
  VoidCallback openLiveChat(
    String conversationId, {
    required void Function(ChatMessage message) onMessage,
    required void Function(ChatReceipt receipt) onReceipt,
    required VoidCallback onConnected,
  }) {
    final channel = _client.channel('conversation:$conversationId', opts: const RealtimeChannelConfig(private: true));
    channel
        .onBroadcast(
          event: 'message',
          callback: (broadcast) => onMessage(ChatMessage.fromRow(broadcast['payload'] as Map<String, dynamic>)),
        )
        .onBroadcast(
          event: 'receipt',
          callback: (broadcast) {
            final receipt = broadcast['payload'] as Map<String, dynamic>;
            onReceipt((
              userId: receipt['user_id'] as String,
              deliveredUpTo: _time(receipt['delivered_up_to']),
              readUpTo: _time(receipt['read_up_to']),
            ));
          },
        )
        .subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) onConnected();
    });
    return () => _client.removeChannel(channel);
  }
}

DateTime? _time(Object? value) => value == null ? null : DateTime.parse(value as String);
