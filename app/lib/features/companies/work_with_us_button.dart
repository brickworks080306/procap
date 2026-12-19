import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/button_spinner.dart';
import '../../l10n/app_localizations.dart';
import 'companies_providers.dart';
import 'companies_repository.dart';

/// Work with us: asks to join the company as an associate, accepts its invite, or shows that the reader works there.
class WorkWithUsButton extends ConsumerStatefulWidget {
  const WorkWithUsButton({super.key, required this.companyId});

  final String companyId;

  @override
  ConsumerState<WorkWithUsButton> createState() => WorkWithUsButtonState();
}

class WorkWithUsButtonState extends ConsumerState<WorkWithUsButton> {
  bool _busy = false;

  Future<void> _run(Future<void> Function(CompaniesRepository repository) change) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await change(ref.read(companiesRepositoryProvider));
      if (!mounted) return;
      ref.invalidate(myAssociateStatusProvider(widget.companyId));
      ref.invalidate(companyOffersProvider(widget.companyId));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() => _run((repository) async {
        final status = await repository.joinCompany(widget.companyId);
        if (!mounted) return;
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(status == AssociateStatus.active ? l10n.associateJoined : l10n.associateRequestSent),
        ));
      });

  Future<void> _leave() => _run((repository) => repository.leaveCompany(widget.companyId));

  /// Leaving cannot be undone by the person alone (the company must approve them again), so it asks first.
  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.leaveCompanyTitle),
        content: Text(l10n.leaveCompanyBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.leaveCompanyButton)),
        ],
      ),
    );
    if (leave == true) await _leave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(myAssociateStatusProvider(widget.companyId));
    if (!status.hasValue) return const SizedBox.shrink();
    final spinner = _busy ? const ButtonSpinner() : null;
    return switch (status.value) {
      AssociateStatus.active => OutlinedButton.icon(
          onPressed: _busy ? null : _confirmLeave,
          icon: spinner ?? const Icon(Icons.badge_outlined),
          label: Text(l10n.youWorkHere),
        ),
      AssociateStatus.applied => OutlinedButton.icon(
          onPressed: _busy ? null : _leave,
          icon: spinner ?? const Icon(Icons.schedule),
          label: Text(l10n.associateRequested),
        ),
      AssociateStatus.invited => Wrap(
          spacing: Spacing.x2,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _join,
              icon: spinner ?? const Icon(Icons.check),
              label: Text(l10n.acceptInvite),
            ),
            TextButton(onPressed: _busy ? null : _leave, child: Text(l10n.declineInvite)),
          ],
        ),
      _ => OutlinedButton.icon(
          onPressed: _busy ? null : _join,
          icon: spinner ?? const Icon(Icons.badge_outlined),
          label: Text(l10n.workWithUs),
        ),
    };
  }
}
