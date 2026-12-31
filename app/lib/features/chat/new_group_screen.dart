import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'chat_repository.dart';
import 'group_invites.dart';
import 'people_picker.dart';

/// A new group, like WhatsApp: a name, then tick connections or people found by name, then Create group.
class NewGroupScreen extends ConsumerStatefulWidget {
  const NewGroupScreen({super.key});

  @override
  ConsumerState<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends ConsumerState<NewGroupScreen> {
  final _nameController = TextEditingController();
  final Set<String> _chosen = {};
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool get _canCreate => _nameController.text.trim().isNotEmpty && _chosen.isNotEmpty && !_creating;

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(chatRepositoryProvider);
    final people = _chosen.toList();
    setState(() {
      _creating = true;
      _error = null;
    });
    try {
      final conversationId = await repository.createGroup(_nameController.text.trim(), people);
      if (mounted) context.pushReplacement('/chats/$conversationId');
      await tellGroupInvitesSent(messenger, l10n, repository, conversationId, people);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newGroup)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x6, Spacing.x2, Spacing.x6, Spacing.x4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?) ...[
                Text(error, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
                const SizedBox(height: Spacing.x2),
              ],
              FilledButton.icon(
                onPressed: _canCreate ? _create : null,
                icon: _creating ? const ButtonSpinner() : const Icon(Icons.group_add),
                label: Text(l10n.createGroup),
              ),
            ],
          ),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(Spacing.x4),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: const [CodePointLimitFormatter(80)],
                decoration: InputDecoration(labelText: l10n.groupName),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
              child: Text(l10n.chooseMembers, style: theme.textTheme.titleMedium),
            ),
          ),
          ConnectionsPicker(
            selected: _chosen,
            onChanged: (personId, chosen) => setState(() => chosen ? _chosen.add(personId) : _chosen.remove(personId)),
          ),
        ],
      ),
    );
  }
}
