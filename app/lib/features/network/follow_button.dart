import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'network_repository.dart';
import 'network_providers.dart';
import '../../core/widgets/undo_snack_bar.dart';

/// Follow, Requested (a private account has not said yes; tap to take it back, with Undo) or Following (tap to
/// stop), like Instagram's.
class FollowButton extends ConsumerStatefulWidget {
  const FollowButton({super.key, required this.personId, this.following});

  final String personId;

  /// Whether the reader follows them, when a list already knows; otherwise the button asks the server.
  final bool? following;

  @override
  ConsumerState<FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends ConsumerState<FollowButton> with AutomaticKeepAliveClientMixin {
  bool _busy = false;

  /// What the last tap changed it to.
  FollowStatus? _status;

  /// In a list that was loaded before the tap, the button remembers it while scrolled out of view.
  @override
  bool get wantKeepAlive => _status != null;

  Future<void> _change(FollowStatus from) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(networkRepositoryProvider);
    setState(() => _busy = true);
    try {
      final to = switch (from) {
        FollowStatus.none => await repository.follow(widget.personId),
        FollowStatus.requested => await repository.cancelFollowRequest(widget.personId).then((_) => FollowStatus.none),
        FollowStatus.following => await repository.unfollow(widget.personId).then((_) => FollowStatus.none),
      };
      if (!mounted) return;
      setState(() => _status = to);
      updateKeepAlive();
      ref.invalidate(followStatusProvider(widget.personId));
      ref.invalidate(followCountsProvider(widget.personId));
      ref.invalidate(canSeeContentProvider(widget.personId));
      ref.invalidate(myFriendsProvider);
      if (from == FollowStatus.requested) {
        messenger.showSnackBar(
          undoSnackBar(context, l10n.requestCancelled, () => mounted ? _change(FollowStatus.none) : null),
        );
      }
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final status =
        _status ??
        switch (widget.following) {
          true => FollowStatus.following,
          false => FollowStatus.none,
          null => ref.watch(followStatusProvider(widget.personId)).value,
        };
    final onPressed = status == null || _busy ? null : () => _change(status);
    final icon = _busy
        ? const ButtonSpinner()
        : Icon(switch (status) {
            FollowStatus.following => Icons.check,
            FollowStatus.requested => Icons.schedule,
            _ => Icons.add,
          });
    final label = Text(switch (status) {
      FollowStatus.following => l10n.followingButton,
      FollowStatus.requested => l10n.requestedButton,
      _ => l10n.followButton,
    });
    return status == FollowStatus.none
        // As tall as the outlined one, and only as wide as its text, so it also fits at the end of a list row.
        ? FilledButton.icon(
            onPressed: onPressed,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            icon: icon,
            label: label,
          )
        : OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label);
  }
}
