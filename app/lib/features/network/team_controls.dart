import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import 'network_providers.dart';
import 'team_repository.dart';

/// Reloads every team list after a change, wherever it shows.
void refreshTeams(WidgetRef ref) {
  ref.invalidate(teamLeadersProvider);
  ref.invalidate(teamMembersProvider);
  ref.invalidate(teamInvitesProvider);
  ref.invalidate(teamLinkProvider);
  ref.invalidate(teamVisibilityProvider);
}

/// Makes a team change on the server, then reloads the team lists; a refusal shows as a friendly message.
Future<void> changeTeam(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(TeamRepository repository) change,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await change(ref.read(teamRepositoryProvider));
    refreshTeams(ref);
  } catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  }
}

/// One person in a team tree: photo (or initials), name and an optional [note] or [below] (a small link under the
/// name); tapping opens their profile. The [highlighted] row is the profile's own person, on a soft tint.
class TeamRow extends StatelessWidget {
  const TeamRow({super.key, required this.person, this.note, this.below, this.trailing, this.highlighted = false});

  final TeamPerson person;
  final String? note;
  final Widget? below;
  final Widget? trailing;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final note = this.note;
    final tile = ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Spacing.x2),
      leading: PersonSquare(name: person.fullName, photoPath: person.photoPath, size: 40, round: true),
      title: Text(
        person.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: below ?? (note == null ? null : Text(note, style: TextStyle(color: colorScheme.onSurfaceVariant))),
      trailing: trailing,
      onTap: highlighted ? null : () => context.push('/profile/people/${person.id}'),
    );
    if (!highlighted) return tile;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.container),
      ),
      child: tile,
    );
  }
}

/// The ⋮ button on a tree row: one action in a sheet from the bottom, like the Connect button's Remove.
class TeamRowMenu extends StatelessWidget {
  const TeamRowMenu({super.key, required this.icon, required this.label, required this.onSelected});

  final IconData icon;
  final String label;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).moreOptions,
    icon: const Icon(Icons.more_vert),
    onPressed: () async {
      final chosen = await showAppSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListTile(leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, true)),
        ),
      );
      if (chosen == true) onSelected();
    },
  );
}

/// Who sees my team, as a small chip ("Followers ▾") that opens a radio list from the bottom, like WhatsApp's
/// privacy settings: Only me, Followers or Everyone, each with a line saying what it means.
class TeamVisibilityChip extends ConsumerWidget {
  const TeamVisibilityChip({super.key});

  static IconData _icon(TeamVisibility visibility) => switch (visibility) {
    TeamVisibility.onlyMe => Icons.lock_outline,
    TeamVisibility.followers => Icons.people_outline,
    TeamVisibility.everyone => Icons.public,
  };

  static String _label(AppLocalizations l10n, TeamVisibility visibility) => switch (visibility) {
    TeamVisibility.onlyMe => l10n.teamOnlyMe,
    TeamVisibility.followers => l10n.teamFollowers,
    TeamVisibility.everyone => l10n.teamEveryone,
  };

  static String _hint(AppLocalizations l10n, TeamVisibility visibility) => switch (visibility) {
    TeamVisibility.onlyMe => l10n.teamOnlyMeHint,
    TeamVisibility.followers => l10n.teamFollowersHint,
    TeamVisibility.everyone => l10n.teamEveryoneHint,
  };

  Future<void> _choose(BuildContext context, WidgetRef ref, TeamVisibility current) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showAppSheet<TeamVisibility>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: RadioGroup<TeamVisibility>(
          groupValue: current,
          onChanged: (visibility) => Navigator.pop(context, visibility),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Spacing.x6, 0, Spacing.x6, Spacing.x2),
                child: Text(l10n.teamWhoSees, style: Theme.of(context).textTheme.titleMedium),
              ),
              for (final visibility in TeamVisibility.values)
                RadioListTile(
                  value: visibility,
                  secondary: Icon(_icon(visibility)),
                  title: Text(_label(l10n, visibility)),
                  subtitle: Text(_hint(l10n, visibility)),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && chosen != current && context.mounted) {
      await changeTeam(context, ref, (repository) => repository.setVisibility(chosen));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(teamVisibilityProvider).value;
    if (current == null) return const SizedBox.shrink();
    return Semantics(
      label: l10n.teamWhoSees,
      child: ActionChip(
        avatar: Icon(_icon(current), size: 18),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(_label(l10n, current)), const Icon(Icons.arrow_drop_down, size: 20)],
        ),
        onPressed: () => _choose(context, ref, current),
      ),
    );
  }
}

/// Leaders asking me into their team: Accept or Decline on each, like follow requests.
class TeamInvites extends ConsumerStatefulWidget {
  const TeamInvites({super.key});

  @override
  ConsumerState<TeamInvites> createState() => _TeamInvitesState();
}

class _TeamInvitesState extends ConsumerState<TeamInvites> {
  final Set<String> _declined = {};

  void _decline(TeamPerson leader, String me) {
    final repository = ref.read(teamRepositoryProvider);
    sendAfterUndo(
      context,
      AppLocalizations.of(context).teamInviteDeclined,
      onHide: () => setState(() => _declined.add(leader.id)),
      onRestore: () {
        if (mounted) setState(() => _declined.remove(leader.id));
      },
      send: () => repository.endLink(leaderId: leader.id, memberId: me),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final invites = ref.watch(teamInvitesProvider).value;
    final me = ref.watch(authServiceProvider).currentUserId;
    final waiting = [...?invites?.items.where((leader) => !_declined.contains(leader.id))];
    if (waiting.isEmpty || me == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.teamInvitesHeading, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: Spacing.x2),
        for (final leader in waiting) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Spacing.x3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      PersonSquare(name: leader.fullName, photoPath: leader.photoPath, size: 44, round: true),
                      const SizedBox(width: Spacing.x3),
                      Expanded(
                        child: _InviteText(text: l10n.teamInviteFrom(leader.fullName), name: leader.fullName),
                      ),
                    ],
                  ),
                  const SizedBox(height: Spacing.x3),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: _compactButton,
                          onPressed: () => changeTeam(context, ref, (repository) => repository.accept(leader.id)),
                          child: Text(l10n.acceptButton),
                        ),
                      ),
                      const SizedBox(width: Spacing.x2),
                      Expanded(
                        child: OutlinedButton(
                          style: _compactButton,
                          onPressed: () => _decline(leader, me),
                          child: Text(l10n.declineButton),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Spacing.x2),
        ],
        if (invites?.hasMore ?? false)
          TextButton(onPressed: ref.read(teamInvitesProvider.notifier).loadMore, child: Text(l10n.showMore)),
        const SizedBox(height: Spacing.x4),
      ],
    );
  }
}

/// The theme's main buttons are tall, for a screen's one main action; inside a card they are a normal size, still a
/// 48 dp touch target.
final _compactButton = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
  shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.element))),
);

/// "Nisha Agarwal wants you in their team" with the name in bold, in either language.
class _InviteText extends StatelessWidget {
  const _InviteText({required this.text, required this.name});

  final String text;
  final String name;

  @override
  Widget build(BuildContext context) {
    final at = text.indexOf(name);
    if (at < 0) return Text(text);
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(
            text: name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: text.substring(at + name.length)),
        ],
      ),
    );
  }
}

/// On someone else's profile: Add to team, or where things stand between you.
class TeamAction extends ConsumerWidget {
  const TeamAction({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final me = ref.watch(authServiceProvider).currentUserId;
    final link = ref.watch(teamLinkProvider(personId)).value;
    if (me == null || link == null) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: switch (link) {
        TeamLink.none => OutlinedButton.icon(
          onPressed: () => changeTeam(context, ref, (repository) => repository.invite(personId)),
          icon: const Icon(Icons.group_add_outlined),
          label: Text(l10n.teamAdd),
        ),
        // Tapping takes the invite back; Undo sends it again.
        TeamLink.inviteSent => OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
            final undo = undoSnackBar(
              context,
              l10n.teamInviteTakenBack,
              () => changeTeam(context, ref, (repository) => repository.invite(personId)),
            );
            await changeTeam(context, ref, (repository) => repository.endLink(leaderId: me, memberId: personId));
            messenger.showSnackBar(undo);
          },
          icon: const Icon(Icons.schedule),
          label: Text(l10n.teamInviteSent),
        ),
        TeamLink.invitedMe => FilledButton.icon(
          onPressed: () => changeTeam(context, ref, (repository) => repository.accept(personId)),
          icon: const Icon(Icons.group_add_outlined),
          label: Text(l10n.teamJoin),
        ),
        TeamLink.myMember => Chip(avatar: const Icon(Icons.check), label: Text(l10n.teamInYourTeam)),
        TeamLink.myLeader => Chip(avatar: const Icon(Icons.check), label: Text(l10n.teamYourLeader)),
      },
    );
  }
}
