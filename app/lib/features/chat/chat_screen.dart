import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../levels/person_level.dart';
import '../moderation/report_repository.dart';
import '../moderation/report_sheet.dart';
import '../verification/verified_name.dart';
import 'chat_composer.dart';
import 'chat_controller.dart';
import 'chat_message.dart';
import 'chat_repository.dart';
import 'group_avatar.dart';
import 'message_bubble.dart';

/// One chat, like WhatsApp: the other person on top, messages with the newest at the bottom, a box to type in.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chat = ref.watch(chatProvider(widget.conversationId));
    final info = ref.watch(chatInfoProvider(widget.conversationId)).value;
    return Scaffold(
      appBar: AppBar(titleSpacing: 0, title: info == null ? null : _title(info)),
      bottomNavigationBar: ChatComposer(conversationId: widget.conversationId),
      body: switch (chat) {
        AsyncValue(:final value?) when value.messages.isEmpty => Center(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x6),
              child: Text(l10n.chatEmpty, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
            ),
          ),
        AsyncValue(:final value?) => _messages(value, l10n),
        AsyncValue(:final error?) => ListView(
            padding: const EdgeInsets.all(Spacing.x6),
            children: [
              Text(friendlyErrorMessage(error, l10n), style: theme.textTheme.bodyLarge),
              TextButton(onPressed: () => ref.invalidate(chatProvider(widget.conversationId)), child: Text(l10n.tryAgain)),
            ],
          ),
        _ => const SkeletonList(),
      },
    );
  }

  /// The other person (tap: their profile), or the group's name (tap: members), like WhatsApp's chat header.
  Widget _title(ChatInfo info) {
    final me = ref.read(authServiceProvider).currentUserId;
    final other = info.members.where((member) => member.id != me).firstOrNull;
    final groupTitle = info.groupTitle;
    if (groupTitle == null && other == null) return const SizedBox.shrink();
    return InkWell(
      onTap: () => groupTitle != null
          ? context.push('/chats/${widget.conversationId}/info')
          : context.push('/people/${other?.id}'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (groupTitle != null) const GroupAvatar(radius: 18) else LevelPhoto(personId: other!.id, name: other.name, photoPath: other.photoPath, size: 36),
            const SizedBox(width: Spacing.x3),
            Expanded(
              child: groupTitle != null
                  ? Text(groupTitle, overflow: TextOverflow.ellipsis)
                  : VerifiedName(other?.name ?? '', verified: other?.verified ?? false),
            ),
          ],
        ),
      ),
    );
  }

  /// Newest at the bottom: the list is reversed, so index 0 is the newest and the last row loads older messages.
  Widget _messages(ChatState state, AppLocalizations l10n) {
    final me = ref.watch(authServiceProvider).currentUserId ?? '';
    final info = ref.watch(chatInfoProvider(widget.conversationId)).value;
    final names = {for (final member in info?.members ?? const <ChatMember>[]) member.id: member.name};
    final controller = ref.read(chatProvider(widget.conversationId).notifier);
    final positions = {for (final (index, message) in state.messages.indexed) message.id: index};
    return ListView.builder(
      reverse: true,
      // Each bubble keeps its own state (a playing voice note) when new messages shift the list.
      findChildIndexCallback: (key) => key is ValueKey<String> ? positions[key.value] : null,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x2),
      itemCount: state.messages.length + 1,
      itemBuilder: (context, index) {
        if (index < state.messages.length) {
          final message = state.messages[index];
          final mine = message.senderId == me;
          // The oldest message of each day gets the day above it, like WhatsApp; the list runs newest first.
          final older = index + 1 < state.messages.length ? state.messages[index + 1] : null;
          final startsDay = older == null ? !state.hasOlder : !_sameDay(older.createdAt, message.createdAt);
          final bubble = MessageBubble(
            message: message,
            mine: mine,
            tick: mine ? tickFor(message, me, info, state.liveReceipts) : null,
            // In a group, others' messages say who wrote them.
            senderName: info?.isGroup == true && !mine ? names[message.senderId] : null,
            onRetry: message.status == MessageStatus.failed ? () => controller.retry(message.id) : null,
            onLongPress: message.senderId == me ? null : () => showReportSheet(context, ref, ReportSubject.message, message.id),
          );
          return KeyedSubtree(
            key: ValueKey(message.id),
            child: startsDay ? Column(children: [DayChip(day: message.createdAt), bubble]) : bubble,
          );
        }
        if (state.loadOlderError case final error?) {
          return TextButton(onPressed: controller.loadOlder, child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'));
        }
        if (state.hasOlder) WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadOlder());
        return const SizedBox(height: Spacing.x4);
      },
    );
  }
}

bool _sameDay(DateTime a, DateTime b) {
  final (x, y) = (a.toLocal(), b.toLocal());
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// "Today", "Yesterday" or the date, centred between messages of different days.
class DayChip extends StatelessWidget {
  const DayChip({super.key, required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final label = _sameDay(day, now)
        ? l10n.chatToday
        : _sameDay(day, now.subtract(const Duration(days: 1)))
            ? l10n.chatYesterday
            : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).format(day.toLocal());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.x2),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: theme.colorScheme.surface,
          shape: StadiumBorder(side: BorderSide(color: theme.colorScheme.outlineVariant)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.x3, vertical: Spacing.x1),
          child: Text(label, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ),
      ),
    );
  }
}
