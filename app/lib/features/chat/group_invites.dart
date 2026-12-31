import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile_photo.dart';
import 'chat_repository.dart';
import 'chats_controller.dart';

/// Someone found the reader by name and asked them into a group. They are in it only once they tap Join.
class GroupInvite {
  const GroupInvite({required this.conversationId, required this.title, required this.inviterName, this.inviterPhotoPath, required this.createdAt});

  factory GroupInvite.fromRow(Map<String, dynamic> row) => GroupInvite(
        conversationId: row['conversation_id'] as String,
        title: row['title'] as String? ?? '',
        inviterName: row['inviter_name'] as String,
        inviterPhotoPath: row['inviter_avatar_path'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String),
      );

  final String conversationId;
  final String title;
  final String inviterName;
  final String? inviterPhotoPath;
  final DateTime createdAt;
}

/// After making a group or adding people: says how many of [people] were asked to join instead of added, if any.
/// Only a message, so a failure to count shows nothing rather than an error.
Future<void> tellGroupInvitesSent(ScaffoldMessengerState messenger, AppLocalizations l10n, ChatRepository repository,
    String conversationId, List<String> people) async {
  try {
    final count = await repository.sentGroupInviteCount(conversationId, people);
    if (count > 0) messenger.showSnackBar(SnackBar(content: Text(l10n.groupInvitesSent(count))));
  } catch (_) {}
}

final groupInvitesProvider =
    AsyncNotifierProvider.autoDispose<GroupInvitesController, PagedList<GroupInvite>>(GroupInvitesController.new);

class GroupInvitesController extends PagedListController<GroupInvite> {
  @override
  int get pageSize => groupInvitesPageSize;

  @override
  Future<List<GroupInvite>> fetchPage(GroupInvite? after) => ref.read(chatRepositoryProvider).fetchGroupInvites(after: after);
}

/// Join opens the group's chat; Decline takes the invite away. Shared by the invites screen and the notification.
class GroupInviteButtons extends ConsumerStatefulWidget {
  const GroupInviteButtons({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<GroupInviteButtons> createState() => _GroupInviteButtonsState();
}

class _GroupInviteButtonsState extends ConsumerState<GroupInviteButtons> {
  bool _busy = false;

  Future<void> _answer({required bool join}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final repository = ref.read(chatRepositoryProvider);
    setState(() => _busy = true);
    try {
      join ? await repository.acceptGroupInvite(widget.conversationId) : await repository.declineGroupInvite(widget.conversationId);
      ref.invalidate(groupInvitesProvider);
      if (join) {
        ref.invalidate(chatsProvider);
        router.push('/chats/${widget.conversationId}');
      } else {
        messenger.showSnackBar(SnackBar(content: Text(l10n.groupInviteDeclined)));
      }
    } catch (error) {
      ref.invalidate(groupInvitesProvider);
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // As wide as their words, not the screen (the theme's buttons fill the width), still 48 dp to tap.
    const compact = Size(48, 48);
    return Wrap(
      spacing: Spacing.x2,
      runSpacing: Spacing.x2,
      children: [
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: compact),
          onPressed: _busy ? null : () => _answer(join: true),
          child: Text(l10n.groupInviteJoin),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: compact),
          onPressed: _busy ? null : () => _answer(join: false),
          child: Text(l10n.groupInviteDecline),
        ),
      ],
    );
  }
}

/// The row at the top of the Chat tab while group invites wait for an answer, like Requests from companies.
class GroupInvitesRow extends ConsumerWidget {
  const GroupInvitesRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invites = ref.watch(groupInvitesProvider).value;
    if (invites == null || invites.items.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colorScheme.primaryContainer,
        child: Icon(Icons.group_add, color: colorScheme.onPrimaryContainer),
      ),
      title: Text(l10n.groupInvites),
      trailing: Badge(label: Text(invites.hasMore ? '${invites.items.length}+' : '${invites.items.length}')),
      onTap: () => context.push('/chats/group-invites'),
    );
  }
}

/// Every group invite waiting for the reader, newest first, each with Join and Decline.
class GroupInvitesScreen extends ConsumerWidget {
  const GroupInvitesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groupInvites)),
      body: switch (ref.watch(groupInvitesProvider)) {
        AsyncValue(:final value?) when value.items.isEmpty =>
          EmptyState(icon: Icons.group_add_outlined, text: l10n.groupInvitesEmpty),
        AsyncValue(:final value?) => RefreshIndicator(
            onRefresh: () => ref.refresh(groupInvitesProvider.future),
            child: ListView.builder(
              itemCount: value.items.length + 1,
              itemBuilder: (context, index) {
                if (index == value.items.length) {
                  return LoadMoreFooter(
                    hasMore: value.hasMore,
                    error: value.loadMoreError,
                    onLoadMore: ref.read(groupInvitesProvider.notifier).loadMore,
                  );
                }
                final invite = value.items[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: Spacing.x1),
                  child: ListTile(
                    leading: ProfileAvatar(photoPath: invite.inviterPhotoPath, radius: 22),
                    title: Text(invite.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.groupInviteFrom(invite.inviterName)),
                        const SizedBox(height: Spacing.x2),
                        GroupInviteButtons(key: ValueKey(invite.conversationId), conversationId: invite.conversationId),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        AsyncValue(:final error?) => EmptyState(icon: Icons.error_outline, text: friendlyErrorMessage(error, l10n)),
        _ => const SkeletonList(),
      },
    );
  }
}
