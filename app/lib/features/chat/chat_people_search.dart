import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import '../search/search_repository.dart';
import 'chat_repository.dart';
import 'chats_controller.dart';

/// Under the matching chats, like WhatsApp: everyone whose name matches [query], each opening a chat with them.
/// People in [exclude] (already in a matching chat above) and the reader are left out. With [nothingAbove] (no chat
/// matched either), finding nobody says so.
class ChatPeopleResults extends ConsumerStatefulWidget {
  const ChatPeopleResults({super.key, required this.query, this.exclude = const {}, this.nothingAbove = false});

  final String query;
  final Set<String> exclude;
  final bool nothingAbove;

  @override
  ConsumerState<ChatPeopleResults> createState() => _ChatPeopleResultsState();
}

class _ChatPeopleResultsState extends ConsumerState<ChatPeopleResults> {
  String? _opening;

  Future<void> _openChat(String personId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() => _opening = personId);
    final String conversationId;
    try {
      conversationId = await ref.read(chatRepositoryProvider).startDirectChat(personId);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      return;
    } finally {
      if (mounted) setState(() => _opening = null);
    }
    final chats = ref.read(chatsProvider.notifier);
    await router.push('/chats/$conversationId');
    // Back from the chat: it now has a message, so it belongs in the list.
    await chats.refresh().catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final myId = ref.watch(authServiceProvider).currentUserId;
    final heading = Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, Spacing.x1),
      child: Text(l10n.searchPeople, style: theme.textTheme.titleMedium),
    );
    return switch (ref.watch(searchResultsProvider(widget.query))) {
      AsyncValue(:final value?) => switch ([
          for (final hit in value)
            if (hit.kind == SearchKind.person && hit.id != myId && !widget.exclude.contains(hit.id)) hit,
        ]) {
          final people when people.isEmpty => widget.nothingAbove
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.x6),
                  child: Text(l10n.searchNothingFound(widget.query), style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                )
              : const SizedBox.shrink(),
          final people => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                for (final person in people)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
                    leading: ProfileAvatar(photoPath: person.photoPath, radius: 24),
                    title: Text(person.title),
                    subtitle: person.detail == null ? null : Text(person.detail!, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: _opening == person.id
                        ? const ButtonSpinner()
                        : Icon(Icons.chat_bubble_outline, color: theme.colorScheme.primary),
                    onTap: _opening == null ? () => _openChat(person.id) : null,
                  ),
              ],
            ),
        },
      AsyncValue(:final error?) => Padding(
          padding: const EdgeInsets.all(Spacing.x4),
          child: Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
        ),
      _ => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [heading, const SkeletonList(rows: 2)]),
    };
  }
}
