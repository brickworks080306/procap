import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../l10n/app_localizations.dart';
import '../chat/chats_controller.dart';
import 'companies_providers.dart';
import 'companies_repository.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../core/widgets/empty_state.dart';

/// The row at the top of the Chat tab while companies are waiting for an answer, like WhatsApp's message requests.
class ContactRequestsRow extends ConsumerWidget {
  const ContactRequestsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(contactRequestsProvider).value?.length ?? 0;
    if (count == 0) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colorScheme.primaryContainer,
        child: Icon(Icons.business_center, color: colorScheme.onPrimaryContainer),
      ),
      title: Text(l10n.requestsFromCompanies),
      trailing: Badge(label: Text('$count')),
      onTap: () => context.push('/chats/company-requests'),
    );
  }
}

/// Companies' requests to contact the reader: Accept opens a chat that starts with their offer; Delete answers no,
/// privately, with Undo for a few seconds.
class ContactRequestsScreen extends ConsumerStatefulWidget {
  const ContactRequestsScreen({super.key});

  @override
  ConsumerState<ContactRequestsScreen> createState() => _ContactRequestsScreenState();
}

class _ContactRequestsScreenState extends ConsumerState<ContactRequestsScreen> {
  /// Deleted on screen, sent to the server once Undo is no longer offered.
  final Set<String> _deleting = {};
  String? _accepting;

  Future<void> _accept(ContactRequest request) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _accepting = request.id);
    try {
      final chatId = await ref.read(companiesRepositoryProvider).acceptContactRequest(request.id);
      ref.invalidate(contactRequestsProvider);
      ref.invalidate(chatsProvider);
      if (mounted) context.pushReplacement('/chats/$chatId');
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _accepting = null);
    }
  }

  Future<void> _delete(ContactRequest request) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(companiesRepositoryProvider);
    setState(() => _deleting.add(request.id));
    final reason = await messenger
        .showSnackBar(undoSnackBar(context, l10n.requestDeleted, () {}))
        .closed;
    if (reason == SnackBarClosedReason.action) {
      if (mounted) setState(() => _deleting.remove(request.id));
      return;
    }
    try {
      await repository.declineContactRequest(request.id);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      if (mounted) setState(() => _deleting.remove(request.id));
      return;
    }
    if (mounted) ref.invalidate(contactRequestsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final requests = ref.watch(contactRequestsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestsFromCompanies)),
      body: switch (requests) {
        AsyncValue(:final value?) => switch (value.where((request) => !_deleting.contains(request.id)).toList()) {
          final shown when shown.isEmpty => Center(
            child: EmptyState(icon: Icons.business_outlined, text: l10n.companyRequestsEmpty),
          ),
          final shown => ListView(
            padding: const EdgeInsets.all(Spacing.x4),
            children: [
              for (final request in shown)
                Card(
                  margin: const EdgeInsets.only(bottom: Spacing.x3),
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.x4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              foregroundImage: request.logoUrl == null ? null : NetworkImage(request.logoUrl!),
                              child: const Icon(Icons.business),
                            ),
                            const SizedBox(width: Spacing.x3),
                            Expanded(child: Text(request.companyName, style: theme.textTheme.titleMedium)),
                          ],
                        ),
                        const SizedBox(height: Spacing.x3),
                        Text(request.message, style: theme.textTheme.bodyLarge),
                        const SizedBox(height: Spacing.x3),
                        Wrap(
                          spacing: Spacing.x2,
                          runSpacing: Spacing.x2,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: _accepting == null ? () => _accept(request) : null,
                              icon: const Icon(Icons.chat),
                              label: Text(l10n.acceptButton),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                              onPressed: _accepting == null ? () => _delete(request) : null,
                              icon: const Icon(Icons.close),
                              label: Text(l10n.declineButton),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        },
        AsyncValue(:final error?) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(contactRequestsProvider),
            child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
          ),
        ),
        _ => const SkeletonList(),
      },
    );
  }
}
