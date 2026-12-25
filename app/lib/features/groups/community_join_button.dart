import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'community_group.dart';
import 'groups_providers.dart';
import 'groups_repository.dart';

/// The design's Join / Joined pill. Tapping Joined leaves at once, with Undo, instead of asking "are you sure?".
class CommunityJoinButton extends ConsumerStatefulWidget {
  const CommunityJoinButton({super.key, required this.group, required this.isMember, this.tall = false});

  final CommunityGroup group;
  final bool isMember;

  /// The larger pill on a community's own page.
  final bool tall;

  @override
  ConsumerState<CommunityJoinButton> createState() => _CommunityJoinButtonState();
}

class _CommunityJoinButtonState extends ConsumerState<CommunityJoinButton> {
  bool _busy = false;

  Future<void> _setMember(bool join) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(groupsRepositoryProvider);
    final groupId = widget.group.id;
    setState(() => _busy = true);
    try {
      await (join ? repository.join(groupId) : repository.leave(groupId));
      ref
        ..invalidate(myGroupRoleProvider(groupId))
        ..invalidate(communityGroupProvider(groupId))
        ..invalidate(groupThreadsProvider(groupId))
        ..invalidate(myGroupsProvider)
        ..invalidate(cityGroupsProvider);
      if (!join) {
        messenger.showSnackBar(SnackBar(
          content: Text(l10n.leftCommunity(widget.group.name)),
          action: SnackBarAction(label: l10n.undo, onPressed: () => _rejoin(repository, groupId)),
        ));
      }
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Undo after leaving; the button may be gone by then, so this does not touch its state.
  Future<void> _rejoin(GroupsRepository repository, String groupId) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await repository.join(groupId);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      return;
    }
    ref
      ..invalidate(myGroupRoleProvider(groupId))
      ..invalidate(communityGroupProvider(groupId))
      ..invalidate(groupThreadsProvider(groupId))
      ..invalidate(myGroupsProvider)
      ..invalidate(cityGroupsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final joined = widget.isMember;
    final label = joined ? l10n.joinedCommunity : l10n.joinCommunity;
    return Semantics(
      toggled: joined,
      child: TextButton(
        onPressed: _busy ? null : () => _setMember(!joined),
        style: TextButton.styleFrom(
          minimumSize: Size(48, widget.tall ? 44 : 34),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: EdgeInsets.symmetric(horizontal: widget.tall ? Spacing.x6 : Spacing.x4),
          shape: StadiumBorder(side: BorderSide(color: ink, width: 1.5)),
          backgroundColor: joined ? ink : Colors.transparent,
          foregroundColor: joined ? theme.colorScheme.surface : ink,
          textStyle: theme.textTheme.labelLarge?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: _busy ? const ButtonSpinner() : Text(label),
      ),
    );
  }
}
