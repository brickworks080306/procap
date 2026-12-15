import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import '../profile/profile.dart';
import 'network_providers.dart';
import 'team_controls.dart';
import 'team_repository.dart';

/// Where the tree's lines run: under the middle of a row's photo (the tile's padding plus half the 40 px photo), less
/// half the line's width.
const _lineOffset = Spacing.x2 + 20 - _lineWidth / 2;
const _lineWidth = 2.0;

/// A profile's team as a tree: the leaders above the person from the top down, the person, then the people under
/// them, each team opening under its leader. On your own profile also your invites, Leave and Remove, and who sees
/// your team; on someone else's, Add to team. The server shows only what the reader may see.
class TeamSection extends ConsumerStatefulWidget {
  const TeamSection({super.key, required this.profile, required this.isMine});

  final Profile profile;
  final bool isMine;

  @override
  ConsumerState<TeamSection> createState() => _TeamSectionState();
}

class _TeamSectionState extends ConsumerState<TeamSection> {
  /// True from Leave until the link is ended (once its Undo bar closes).
  bool _leaving = false;

  void _leave(TeamPerson leader) {
    final repository = ref.read(teamRepositoryProvider);
    void stay() {
      if (mounted) setState(() => _leaving = false);
    }

    sendAfterUndo(
      context,
      AppLocalizations.of(context).teamLeft,
      onHide: () => setState(() => _leaving = true),
      onRestore: stay,
      send: () async {
        await repository.endLink(leaderId: leader.id, memberId: widget.profile.id);
        if (mounted) refreshTeams(ref);
        stay();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = widget.profile;
    final leaders = ref.watch(teamLeadersProvider(profile.id));
    final members = ref.watch(teamMembersProvider(profile.id));
    final shownLeaders = _leaving ? const <TeamPerson>[] : leaders.value ?? const [];
    final hasTeam = shownLeaders.isNotEmpty || (members.value?.items.isNotEmpty ?? false);

    // The chain of leaders runs straight down to the person, so a long chain still fits a small screen; only the
    // teams under the person step in.
    final tree = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, leader) in shownLeaders.indexed) ...[
          if (widget.isMine && index == shownLeaders.length - 1)
            TeamRow(
              person: leader,
              note: l10n.teamYourLeader,
              trailing: TeamRowMenu(icon: Icons.logout, label: l10n.teamLeave, onSelected: () => _leave(leader)),
            )
          else
            TeamRow(person: leader),
          const _Connector(),
        ],
        TeamRow(
          person: TeamPerson(id: profile.id, fullName: profile.fullName, photoPath: profile.photoPath),
          note: widget.isMine ? l10n.teamYou : null,
          highlighted: true,
        ),
        _Indented(child: _MembersTree(leaderId: profile.id, removable: widget.isMine)),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.isMine) const TeamInvites(),
        Row(
          children: [
            Expanded(child: Text(widget.isMine ? l10n.teamMyTeam : l10n.profileTeam, style: Theme.of(context).textTheme.titleMedium)),
            if (widget.isMine) const TeamVisibilityChip(),
          ],
        ),
        const SizedBox(height: Spacing.x2),
        if (!widget.isMine) ...[TeamAction(personId: profile.id), const SizedBox(height: Spacing.x2)],
        switch ((leaders, members)) {
          (AsyncValue(:final error?), _) || (_, AsyncValue(:final error?)) => Column(
              children: [
                Text(friendlyErrorMessage(error, l10n), textAlign: TextAlign.center),
                TextButton(onPressed: () => refreshTeams(ref), child: Text(l10n.tryAgain)),
              ],
            ),
          (AsyncValue(hasValue: true), AsyncValue(hasValue: true)) when hasTeam => tree,
          (AsyncValue(hasValue: true), AsyncValue(hasValue: true)) => widget.isMine
              ? Padding(
                  padding: const EdgeInsets.all(Spacing.x4),
                  child: Text(l10n.teamEmpty, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                )
              : const SizedBox.shrink(),
          _ => const SkeletonList(rows: 3),
        },
      ],
    );
  }
}

/// The people under [leaderId], newest first. A member who leads a team the reader may see opens it in place.
/// [removable] adds Remove, with Undo, on your own members.
class _MembersTree extends ConsumerStatefulWidget {
  const _MembersTree({required this.leaderId, required this.removable});

  final String leaderId;
  final bool removable;

  @override
  ConsumerState<_MembersTree> createState() => _MembersTreeState();
}

class _MembersTreeState extends ConsumerState<_MembersTree> {
  final Set<String> _open = {};

  /// Removed on screen; each is sent once its Undo bar closes.
  final Set<String> _removed = {};

  void _remove(TeamPerson member) {
    final repository = ref.read(teamRepositoryProvider);
    sendAfterUndo(
      context,
      AppLocalizations.of(context).teamRemoved,
      onHide: () => setState(() => _removed.add(member.id)),
      onRestore: () {
        if (mounted) setState(() => _removed.remove(member.id));
      },
      send: () async {
        await repository.endLink(leaderId: widget.leaderId, memberId: member.id);
        if (mounted) refreshTeams(ref);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = teamMembersProvider(widget.leaderId);
    return switch (ref.watch(provider)) {
      AsyncValue(:final value?) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final member in value.items.where((member) => !_removed.contains(member.id))) ...[
              TeamRow(
                person: member,
                // A small link under the name, with a word, so long names still fit beside the ⋮.
                below: member.leadsTeam
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: inlineTextButtonStyle.copyWith(
                            padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            minimumSize: const WidgetStatePropertyAll(Size(0, 32)),
                          ),
                          onPressed: () => setState(() => _open.contains(member.id) ? _open.remove(member.id) : _open.add(member.id)),
                          icon: Icon(_open.contains(member.id) ? Icons.expand_less : Icons.expand_more, size: 18),
                          label: Text(_open.contains(member.id) ? l10n.teamHide : l10n.teamShow),
                          iconAlignment: IconAlignment.end,
                        ),
                      )
                    : null,
                trailing: widget.removable
                    ? TeamRowMenu(icon: Icons.person_remove_outlined, label: l10n.teamRemove, onSelected: () => _remove(member))
                    : null,
              ),
              if (_open.contains(member.id)) _Indented(child: _MembersTree(leaderId: member.id, removable: false)),
            ],
            // A button, not a footer that loads by itself: the tree sits inside the profile's own scrolling page.
            if (value.hasMore || value.loadMoreError != null)
              TextButton(onPressed: ref.read(provider.notifier).loadMore, child: Text(l10n.showMore)),
          ],
        ),
      AsyncValue(:final error?) =>
        TextButton(onPressed: () => ref.invalidate(provider), child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}')),
      _ => const SkeletonList(rows: 2),
    };
  }
}

/// The line joining a leader to the person under them, below the leader's photo.
class _Connector extends StatelessWidget {
  const _Connector();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: _lineOffset),
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            height: Spacing.x3,
            child: VerticalDivider(width: _lineWidth, thickness: _lineWidth, color: Theme.of(context).colorScheme.outlineVariant),
          ),
        ),
      );
}

/// A branch of the tree: indented, with a line down its left side joining it to the row above.
class _Indented extends StatelessWidget {
  const _Indented({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: _lineOffset),
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border(left: BorderSide(color: Theme.of(context).colorScheme.outlineVariant, width: _lineWidth))),
          child: Padding(padding: const EdgeInsets.only(left: Spacing.x3), child: child),
        ),
      );
}
