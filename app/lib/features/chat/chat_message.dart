import 'dart:typed_data';

/// Where the reader's own message is: on its way, failed to send (tap to retry), or saved on the server.
/// Messages from others are always [sent].
enum MessageStatus { sending, failed, sent }

/// What a message holds; [name] matches messages.kind in the database.
enum MessageKind { text, photo, voice, post }

/// One chat message: text, a photo (with an optional caption), a voice note, or a shared post (with an optional note).
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.createdAt,
    this.body,
    this.kind = MessageKind.text,
    this.mediaPath,
    this.mediaWidth,
    this.mediaHeight,
    this.mediaDurationMs,
    this.postId,
    this.storyId,
    this.status = MessageStatus.sent,
    this.localMedia,
  });

  /// Made on the phone, so a retried send is saved once and the live copy replaces the one being sent.
  final String id;
  final String conversationId;
  final String senderId;
  final DateTime createdAt;
  final String? body;
  final MessageKind kind;

  /// The photo or voice note in the chat-media bucket: `<conversation>/<message id>.jpg` or `.m4a`.
  final String? mediaPath;
  final int? mediaWidth;
  final int? mediaHeight;
  final int? mediaDurationMs;

  /// The post a [MessageKind.post] message shares.
  final String? postId;

  /// The story this message replies to. Stories expire, so it may no longer be there.
  final String? storyId;
  final MessageStatus status;

  /// The file itself while the reader's own photo or voice note is being sent (shown at once, kept for a retry).
  /// Never saved on the phone.
  final Uint8List? localMedia;

  static const columns = 'id, conversation_id, sender_id, body, created_at, kind, media_path, media_width, media_height, media_duration_ms, post_id, story_id';

  /// From a database row, a live broadcast, or the copy saved on the phone (all the same shape).
  factory ChatMessage.fromRow(Map<String, dynamic> row) => ChatMessage(
        id: row['id'] as String,
        conversationId: row['conversation_id'] as String,
        senderId: row['sender_id'] as String,
        body: row['body'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String),
        kind: MessageKind.values.byName(row['kind'] as String? ?? 'text'),
        mediaPath: row['media_path'] as String?,
        mediaWidth: row['media_width'] as int?,
        mediaHeight: row['media_height'] as int?,
        mediaDurationMs: row['media_duration_ms'] as int?,
        postId: row['post_id'] as String?,
        storyId: row['story_id'] as String?,
      );

  Map<String, Object?> toRow() => {
        'id': id,
        'conversation_id': conversationId,
        'sender_id': senderId,
        'body': body,
        'created_at': createdAt.toUtc().toIso8601String(),
        'kind': kind.name,
        'media_path': mediaPath,
        'media_width': mediaWidth,
        'media_height': mediaHeight,
        'media_duration_ms': mediaDurationMs,
        'post_id': postId,
        'story_id': storyId,
      };

  ChatMessage copyWith({MessageStatus? status, DateTime? createdAt}) => ChatMessage(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        createdAt: createdAt ?? this.createdAt,
        body: body,
        kind: kind,
        mediaPath: mediaPath,
        mediaWidth: mediaWidth,
        mediaHeight: mediaHeight,
        mediaDurationMs: mediaDurationMs,
        postId: postId,
        storyId: storyId,
        status: status ?? this.status,
        localMedia: localMedia,
      );

  ChatMessage withStatus(MessageStatus status) => copyWith(status: status);
}
