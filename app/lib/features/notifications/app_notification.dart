import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// The kinds people can turn on and off; [code] matches notifications.kind in the database. Other kinds (from
/// Rashika's features) show a general line until they get their own.
enum NotificationKind {
  postLiked('post_liked', Icons.thumb_up_outlined),
  postCommented('post_commented', Icons.mode_comment_outlined),
  commentReplied('comment_replied', Icons.reply),
  commentLiked('comment_liked', Icons.favorite_border),
  connectionRequested('connection_requested', Icons.person_add_alt_1),
  connectionAccepted('connection_accepted', Icons.people_alt_outlined),
  newFollower('new_follower', Icons.person_add_alt),
  followRequested('follow_requested', Icons.lock_outline),
  followAccepted('follow_accepted', Icons.how_to_reg_outlined),
  teamInvite('team_invite', Icons.group_add_outlined),
  teamJoined('team_joined', Icons.groups_outlined),
  groupInvite('group_invite', Icons.group_add);

  const NotificationKind(this.code, this.icon);

  final String code;
  final IconData icon;

  static NotificationKind? fromCode(String code) => values.where((kind) => kind.code == code).firstOrNull;

  /// The switch's label in notification settings.
  String settingLabel(AppLocalizations l10n) => switch (this) {
        NotificationKind.postLiked => l10n.notifySettingLikes,
        NotificationKind.postCommented => l10n.notifySettingComments,
        NotificationKind.commentReplied => l10n.notifySettingReplies,
        NotificationKind.commentLiked => l10n.notifySettingCommentLikes,
        NotificationKind.connectionRequested => l10n.notifySettingRequests,
        NotificationKind.connectionAccepted => l10n.notifySettingAccepted,
        NotificationKind.newFollower => l10n.notifySettingNewFollowers,
        NotificationKind.followRequested => l10n.followRequests,
        NotificationKind.followAccepted => l10n.notifySettingFollowAccepted,
        NotificationKind.teamInvite => l10n.notifySettingTeamInvites,
        NotificationKind.teamJoined => l10n.notifySettingTeamJoined,
        NotificationKind.groupInvite => l10n.notifySettingGroupInvites,
      };
}

/// Switches for chat pushes; [code] is the notification_settings kind the server checks before pushing a message.
enum ChatPushSwitch {
  chatMessages('chat_message', Icons.chat_bubble_outline),
  messagePreview('message_preview', Icons.visibility_outlined);

  const ChatPushSwitch(this.code, this.icon);

  final String code;
  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
        ChatPushSwitch.chatMessages => l10n.notifySettingChatMessages,
        ChatPushSwitch.messagePreview => l10n.notifySettingMessagePreview,
      };
}

/// One notification in the list.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kindCode,
    required this.createdAt,
    this.actorId,
    this.actorName,
    this.actorPhotoPath,
    this.subjectId,
    this.comment,
    this.readAt,
  });

  final int id;
  final String kindCode;
  final DateTime createdAt;
  final String? actorId;
  final String? actorName;
  final String? actorPhotoPath;
  final String? subjectId;

  /// The comment it is about (comments, replies and comment likes); null for other kinds, for older notifications,
  /// and once the comment is gone or hidden.
  final NotifiedComment? comment;
  final DateTime? readAt;

  static const columns = 'id, kind, created_at, actor_id, subject_id, read_at, '
      'actor:profiles!notifications_actor_id_fkey(full_name, avatar_path), '
      'comment:post_comments!notifications_comment_id_fkey(id, parent_id, body, like_count, my_like:comment_likes(user_id))';

  NotificationKind? get kind => NotificationKind.fromCode(kindCode);

  factory AppNotification.fromRow(Map<String, dynamic> row) {
    final actor = row['actor'] as Map<String, dynamic>?;
    final comment = row['comment'] as Map<String, dynamic>?;
    return AppNotification(
      id: row['id'] as int,
      kindCode: row['kind'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
      actorId: row['actor_id'] as String?,
      actorName: actor?['full_name'] as String?,
      actorPhotoPath: actor?['avatar_path'] as String?,
      subjectId: row['subject_id'] as String?,
      comment: comment == null
          ? null
          : NotifiedComment(
              id: comment['id'] as String,
              parentId: comment['parent_id'] as String?,
              body: comment['body'] as String,
              likeCount: comment['like_count'] as int,
              likedByMe: (comment['my_like'] as List<dynamic>).isNotEmpty,
            ),
      readAt: row['read_at'] == null ? null : DateTime.parse(row['read_at'] as String),
    );
  }

  /// "Ravi liked your post", in the reader's language.
  String text(AppLocalizations l10n) {
    final name = actorName ?? l10n.someone;
    return switch (kind) {
      NotificationKind.postLiked => l10n.notifyPostLiked(name),
      NotificationKind.postCommented => l10n.notifyPostCommented(name),
      NotificationKind.commentReplied => l10n.notifyCommentReplied(name),
      NotificationKind.commentLiked => l10n.notifyCommentLiked(name),
      NotificationKind.connectionRequested => l10n.notifyConnectionRequested(name),
      NotificationKind.connectionAccepted => l10n.notifyConnectionAccepted(name),
      NotificationKind.newFollower => l10n.notifyNewFollower(name),
      NotificationKind.followRequested => l10n.notifyFollowRequested(name),
      NotificationKind.followAccepted => l10n.notifyFollowAccepted(name),
      NotificationKind.teamInvite => l10n.notifyTeamInvite(name),
      NotificationKind.teamJoined => l10n.notifyTeamJoined(name),
      NotificationKind.groupInvite => l10n.notifyGroupInvite(name),
      // Notices from the ProCap team, which cannot be turned off.
      null => switch (kindCode) {
          'content_removed' => l10n.notifyContentRemoved,
          'moderation_warning' => l10n.notifyModerationWarning,
          'verification_approved' => l10n.notifyVerificationApproved,
          'verification_rejected' => l10n.notifyVerificationRejected,
          'business_approved' => l10n.notifyBusinessApproved,
          'business_rejected' => l10n.notifyBusinessRejected,
          'course_approved' => l10n.notifyCourseApproved,
          'course_rejected' => l10n.notifyCourseRejected,
          'contact_request' => l10n.notifyContactRequest(name),
          'company_invite' => l10n.notifyCompanyInvite(name),
          _ => l10n.notifyGeneral,
        },
    };
  }

  /// Where tapping it goes, or null if nowhere yet.
  String? get route => switch (kind) {
        NotificationKind.postLiked ||
        NotificationKind.postCommented ||
        NotificationKind.commentReplied ||
        NotificationKind.commentLiked =>
          subjectId == null ? null : '/home/posts/$subjectId/comments',
        NotificationKind.connectionRequested => '/profile/network',
        NotificationKind.connectionAccepted ||
        NotificationKind.newFollower ||
        NotificationKind.followAccepted ||
        NotificationKind.teamJoined =>
          actorId == null ? null : '/home/people/$actorId',
        NotificationKind.followRequested => '/home/notifications/follow-requests',
        NotificationKind.teamInvite => '/profile?tab=team',
        NotificationKind.groupInvite => '/chats/group-invites',
        null => switch (kindCode) {
            'verification_rejected' => '/profile/verify',
            'business_approved' || 'business_rejected' => '/profile/business',
            'course_approved' || 'course_rejected' => '/profile/courses',
            'contact_request' => '/chats/company-requests',
            'company_invite' => subjectId == null ? null : '/home/companies/$subjectId',
            _ => null,
          },
      };
}

/// The comment a notification is about, as the list shows it.
class NotifiedComment {
  const NotifiedComment({required this.id, this.parentId, required this.body, required this.likeCount, required this.likedByMe});

  final String id;

  /// The comment this one replies to, or null for a comment on the post itself.
  final String? parentId;
  final String body;
  final int likeCount;
  final bool likedByMe;
}
