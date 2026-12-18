import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'connections_repository.dart';
import 'network_providers.dart';
import '../../core/widgets/undo_snack_bar.dart';

/// Refreshes everything that shows connections after one changes.
void refreshNetwork(WidgetRef ref, String personId) {
  ref.invalidate(connectionStatusProvider(personId));
  ref.invalidate(canSeeContentProvider(personId));
  ref.invalidate(connectionRequestsProvider);
  ref.invalidate(connectionSuggestionsProvider);
  ref.invalidate(myConnectionsProvider);
}

/// Connect, Requested (tap to cancel, with Undo), Accept, or Connected (tap to remove), like Facebook's
/// Add friend button.
class ConnectButton extends ConsumerStatefulWidget {
  const ConnectButton({super.key, required this.personId});

  final String personId;

  @override
  ConsumerState<ConnectButton> createState() => _ConnectButtonState();
}

class _ConnectButtonState extends ConsumerState<ConnectButton> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(ConnectionsRepository repository) change, {SnackBar? done}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await change(ref.read(connectionsRepositoryProvider));
      if (!mounted) return;
      refreshNetwork(ref, widget.personId);
      if (done != null) messenger.showSnackBar(done);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRemove() async {
    final l10n = AppLocalizations.of(context);
    final remove = await showAppSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.person_remove_outlined),
          title: Text(l10n.removeConnection),
          onTap: () => Navigator.pop(context, true),
        ),
      ),
    );
    if (remove == true) await _run((repository) => repository.remove(widget.personId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final statusValue = ref.watch(connectionStatusProvider(widget.personId));
    final status = statusValue.value;
    if (status == null) {
      // Could not load (offline): offer to try again rather than spinning for ever.
      if (statusValue.hasError) {
        return OutlinedButton.icon(
          onPressed: () => ref.invalidate(connectionStatusProvider(widget.personId)),
          icon: const Icon(Icons.refresh),
          label: Text(l10n.tryAgain),
        );
      }
      return const OutlinedButton(onPressed: null, child: ButtonSpinner());
    }
    final icon = _busy ? const ButtonSpinner() : null;
    return switch (status) {
      ConnectionStatus.none => FilledButton.icon(
        onPressed: _busy ? null : () => _run((repository) => repository.request(widget.personId)),
        icon: icon ?? const Icon(Icons.person_add_alt_1),
        label: Text(l10n.connectButton),
      ),
      ConnectionStatus.requested => OutlinedButton.icon(
        onPressed: _busy
            ? null
            : () => _run(
                (repository) => repository.remove(widget.personId),
                done: undoSnackBar(
                  context,
                  l10n.requestCancelled,
                  () => mounted ? _run((repository) => repository.request(widget.personId)) : null,
                ),
              ),
        icon: icon ?? const Icon(Icons.schedule),
        label: Text(l10n.requestedButton),
      ),
      ConnectionStatus.requestReceived => FilledButton.icon(
        onPressed: _busy ? null : () => _run((repository) => repository.accept(widget.personId)),
        icon: icon ?? const Icon(Icons.check),
        label: Text(l10n.acceptButton),
      ),
      ConnectionStatus.connected => OutlinedButton.icon(
        onPressed: _busy ? null : _confirmRemove,
        icon: icon ?? const Icon(Icons.people_alt_outlined),
        label: Text(l10n.connectedButton),
      ),
    };
  }
}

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

class _FollowButtonState extends ConsumerState<FollowButton> {
  bool _busy = false;

  /// What the last tap changed it to.
  FollowStatus? _status;

  Future<void> _change(FollowStatus from) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(connectionsRepositoryProvider);
    setState(() => _busy = true);
    try {
      final to = switch (from) {
        FollowStatus.none => await repository.follow(widget.personId),
        FollowStatus.requested => await repository.cancelFollowRequest(widget.personId).then((_) => FollowStatus.none),
        FollowStatus.following => await repository.unfollow(widget.personId).then((_) => FollowStatus.none),
      };
      if (!mounted) return;
      setState(() => _status = to);
      ref.invalidate(followStatusProvider(widget.personId));
      ref.invalidate(followCountsProvider(widget.personId));
      ref.invalidate(canSeeContentProvider(widget.personId));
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
    final l10n = AppLocalizations.of(context);
    final status =
        _status ??
        switch (widget.following) {
          true => FollowStatus.following,
          false => FollowStatus.none,
          null => ref.watch(followStatusProvider(widget.personId)).value,
        };
    return OutlinedButton.icon(
      onPressed: status == null || _busy ? null : () => _change(status),
      icon: _busy
          ? const ButtonSpinner()
          : Icon(switch (status) {
              FollowStatus.following => Icons.check,
              FollowStatus.requested => Icons.schedule,
              _ => Icons.add,
            }),
      label: Text(switch (status) {
        FollowStatus.following => l10n.followingButton,
        FollowStatus.requested => l10n.requestedButton,
        _ => l10n.followButton,
      }),
    );
  }
}
