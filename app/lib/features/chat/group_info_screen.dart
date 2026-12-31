import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import 'chat_controller.dart';
import 'chat_repository.dart';
import 'chats_controller.dart';
import 'group_invites.dart';
import 'people_picker.dart';

/// A group's members, like WhatsApp's group info: admins add people and remove members; anyone can leave.
class GroupInfoScreen extends ConsumerWidget {
  const GroupInfoScreen({super.key, required this.conversationId});

  final String conversationId;

  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function(ChatRepository repository) change,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await change(ref.read(chatRepositoryProvider));
      ref.invalidate(chatInfoProvider(conversationId));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  Future<void> _leave(BuildContext context, WidgetRef ref, String me) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(chatRepositoryProvider).removeGroupMember(conversationId, me);
      ref.invalidate(chatsProvider);
      if (context.mounted) context.go('/chat');
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(authServiceProvider).currentUserId ?? '';
    final info = ref.watch(chatInfoProvider(conversationId));
    return Scaffold(
      appBar: AppBar(title: Text(info.value?.groupTitle ?? '')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x6, Spacing.x2, Spacing.x6, Spacing.x4),
          child: OutlinedButton.icon(
            onPressed: () => _leave(context, ref, me),
            icon: const Icon(Icons.logout),
            label: Text(l10n.leaveGroup),
          ),
        ),
      ),
      body: switch (info) {
        AsyncValue(:final value?) => _members(context, ref, value, me),
        AsyncValue(:final error?) => Center(child: Text(friendlyErrorMessage(error, l10n))),
        _ => const SkeletonList(),
      },
    );
  }

  Widget _members(BuildContext context, WidgetRef ref, ChatInfo info, String me) {
    final l10n = AppLocalizations.of(context);
    final iAmAdmin = info.members.any((member) => member.id == me && member.isAdmin);
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, Spacing.x2),
          child: Text('${l10n.groupMembers} · ${info.members.length}', style: Theme.of(context).textTheme.titleMedium),
        ),
        if (iAmAdmin)
          ListTile(
            leading: const Icon(Icons.person_add_alt_1),
            title: Text(l10n.addPeople),
            onTap: () async {
              final people = await _pickPeople(context, {for (final member in info.members) member.id});
              if (people.isNotEmpty && context.mounted) {
                final l10n = AppLocalizations.of(context);
                final messenger = ScaffoldMessenger.of(context);
                await _change(context, ref, (repository) async {
                  await repository.addGroupMembers(conversationId, people);
                  await tellGroupInvitesSent(messenger, l10n, repository, conversationId, people);
                });
              }
            },
          ),
        for (final member in info.members)
          ListTile(
            leading: ProfileAvatar(photoPath: member.photoPath, radius: 20),
            title: Text(member.name),
            subtitle: member.isAdmin ? Text(l10n.groupAdmin) : null,
            trailing: iAmAdmin && member.id != me
                ? TextButton(
                    // As wide as its word, not the screen (the theme's buttons fill the width), still 48 dp to tap.
                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: () =>
                        _change(context, ref, (repository) => repository.removeGroupMember(conversationId, member.id)),
                    child: Text(l10n.removeFromGroup),
                  )
                : null,
          ),
      ],
    );
  }

  /// A sheet of people not yet in the group (connections, or anyone found by name); returns the ones ticked.
  Future<List<String>> _pickPeople(BuildContext context, Set<String> inGroup) async {
    final l10n = AppLocalizations.of(context);
    final chosen = <String>{};
    final added = await showAppSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.8,
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      ConnectionsPicker(
                        selected: chosen,
                        exclude: inGroup,
                        onChanged: (personId, isChosen) =>
                            setSheetState(() => isChosen ? chosen.add(personId) : chosen.remove(personId)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.x4),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: chosen.isEmpty ? null : () => Navigator.pop(context, true),
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Text(l10n.addButton),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return added == true ? chosen.toList() : const [];
  }
}
