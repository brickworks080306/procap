import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_tab.dart';
import '../../core/friendly_error_message.dart';
import '../../core/live_signals.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../bytes/bytes_row.dart';
import '../companies/companies_providers.dart';
import '../companies/contact_requests_screen.dart';
import '../feed/post_card.dart';
import '../levels/person_level.dart';
import '../profile/profile_photo.dart';
import '../search/search_repository.dart';
import 'chat_message.dart';
import 'chat_summary.dart';
import 'group_avatar.dart';
import 'chat_people_search.dart';
import 'group_invites.dart';
import 'chats_controller.dart';
import '../../core/widgets/load_more_footer.dart';

/// Which chats the Messages page shows.
enum _ChatFilter { all, unread, groups }

/// Messages, opened from the top bar: the Bytes row, then every chat, newest message first, like WhatsApp's Chats
/// screen, with a search box and All / Unread / Groups.
class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  _ChatFilter _filter = _ChatFilter.all;
  String _search = '';

  // shortcut: search and the filters apply to the chats loaded so far (20 a page, more as the list scrolls), not a
  // server search; enough while people have few chats.
  bool _shows(ChatSummary chat) =>
      chat.name.toLowerCase().contains(_search) &&
      switch (_filter) {
        _ChatFilter.all => true,
        _ChatFilter.unread => chat.unread,
        _ChatFilter.groups => chat.isGroup,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chats = ref.watch(chatsProvider);
    ref.watch(liveSignalsProvider);
    final unread = ref.watch(unreadChatsProvider).value ?? 0;
    final pill = OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: theme.colorScheme.outlineVariant));
    final header = <Widget>[
      PageTitle(title: l10n.messages, subtitle: unread > 0 ? l10n.unreadChats(unread) : l10n.allCaughtUp),
      // Bytes sit at the top of Messages, like notes at the top of Instagram's chats.
      const BytesRow(),
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, 0),
        child: TextField(
          decoration: InputDecoration(
            hintText: l10n.searchChats,
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: theme.colorScheme.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x4, vertical: Spacing.x3),
            border: pill,
            enabledBorder: pill,
            focusedBorder: pill.copyWith(borderSide: BorderSide(color: theme.colorScheme.onSurface, width: 2)),
          ),
          onChanged: (text) => setState(() => _search = text.trim().toLowerCase()),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x3, Spacing.x4, Spacing.x2),
        child: Wrap(
          spacing: Spacing.x2,
          children: [
            for (final (filter, label) in [
              (_ChatFilter.all, l10n.all),
              (_ChatFilter.unread, l10n.unread),
              (_ChatFilter.groups, l10n.groups),
            ])
              ChoiceChip(label: Text(label), selected: _filter == filter, onSelected: (_) => setState(() => _filter = filter)),
          ],
        ),
      ),
      const ContactRequestsRow(),
      const GroupInvitesRow(),
    ];
    return Scaffold(
      appBar: AppBar(
        // Opened from the top bar, so Back returns there; after a jump straight here, Back goes to the Feed.
        leading: context.canPop() ? null : BackButton(onPressed: () => context.go(AppTab.home.path)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/chats/new-group'),
        icon: const Icon(Icons.group_add),
        label: Text(l10n.newGroup),
      ),
      body: RefreshIndicator(
        onRefresh: () {
          ref.invalidate(contactRequestsProvider);
          ref.invalidate(unreadChatsProvider);
          ref.invalidate(bytesRowProvider);
          return ref.read(chatsProvider.notifier).refresh().catchError((Object error) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
            }
          });
        },
        child: switch (chats) {
          AsyncValue(:final value?) => () {
              final shown = value.chats.where(_shows).toList();
              // From the server's minimum on, people matching the name come after the chats, to start a chat with.
              final searchingPeople = _search.length >= searchMinLength;
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: Spacing.x8 * 2),
                itemCount: header.length + shown.length + 1,
                itemBuilder: (context, index) {
                  if (index < header.length) return header[index];
                  final row = index - header.length;
                  if (row < shown.length) return _ChatRow(chat: shown[row]);
                  if (searchingPeople) {
                    return ChatPeopleResults(
                      query: _search,
                      exclude: {for (final chat in shown) ?chat.otherPersonId},
                      nothingAbove: shown.isEmpty,
                    );
                  }
                  if (shown.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(Spacing.x6),
                      child: Text(
                        value.chats.isEmpty ? l10n.chatsEmpty : l10n.noMatchingChats,
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return LoadMoreFooter(
                    hasMore: value.hasMore,
                    error: value.loadMoreError,
                    onLoadMore: ref.read(chatsProvider.notifier).loadMore,
                  );
                },
              );
            }(),
          AsyncValue(:final error?) => ListView(
              padding: const EdgeInsets.all(Spacing.x6),
              children: [
                Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge),
                TextButton(onPressed: () => ref.invalidate(chatsProvider), child: Text(l10n.tryAgain)),
              ],
            ),
          _ => const SkeletonList(),
        },
      ),
    );
  }
}

class _ChatRow extends ConsumerWidget {
  const _ChatRow({required this.chat});

  final ChatSummary chat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    final mine = chat.lastSenderId == ref.watch(authServiceProvider).currentUserId;
    final time = postTimeLabel(chat.lastMessageAt, DateTime.now(), l10n, Localizations.localeOf(context).toLanguageTag());
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x2 + 1),
      child: Material(
        color: colors.tile,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            final chats = ref.read(chatsProvider.notifier);
            await context.push('/chats/${chat.conversationId}');
            // Back from the chat: its last message and what is unread may have changed.
            if (context.mounted) ref.invalidate(unreadChatsProvider);
            await chats.refresh().catchError((Object _) {});
          },
          child: Padding(
            padding: const EdgeInsets.all(Spacing.x3 + 1),
            child: Row(
              children: [
                switch (chat.otherPersonId) {
                  final otherId? when !chat.isGroup => LevelPhoto(personId: otherId, name: chat.name, photoPath: chat.otherPhotoPath, size: 48),
                  _ when chat.isGroup => const GroupAvatar(),
                  _ => PersonSquare(name: chat.name, photoPath: chat.otherPhotoPath, size: 48),
                },
                const SizedBox(width: Spacing.x3 + 1),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: colors.onTile),
                            ),
                          ),
                          const SizedBox(width: Spacing.x2),
                          Text(time, style: TextStyle(fontSize: 12, color: colors.onTileMuted)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              mine ? l10n.chatPreviewMine(_preview(chat, l10n)) : _preview(chat, l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: chat.unread ? colors.onTile : colors.onTileMuted,
                                fontWeight: chat.unread ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (chat.unread)
                            Semantics(
                              label: l10n.unread,
                              child: Container(
                                margin: const EdgeInsets.only(left: Spacing.x2),
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(color: colors.onTile, shape: BoxShape.circle),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The last message as the chat list shows it: its text, or what it was (photo with its caption, voice message).
String _preview(ChatSummary chat, AppLocalizations l10n) => switch (chat.lastMessageKind) {
      MessageKind.text => chat.lastMessagePreview,
      MessageKind.photo => chat.lastMessagePreview.isEmpty ? '📷 ${l10n.chatPhoto}' : '📷 ${chat.lastMessagePreview}',
      MessageKind.voice => '🎤 ${l10n.chatVoiceMessage}',
      MessageKind.post => chat.lastMessagePreview.isEmpty ? '↗ ${l10n.chatSharedPost}' : '↗ ${chat.lastMessagePreview}',
    };
