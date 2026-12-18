import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/code_point_limit_formatter.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import 'portfolio_repository.dart';
import '../../core/widgets/undo_snack_bar.dart';

/// The Portfolio part of a profile: projects worked on and achievements, newest first. On one's own profile it also
/// offers Add, and a remove button on each item (with Undo).
class PortfolioSection extends ConsumerWidget {
  const PortfolioSection({super.key, required this.userId, required this.isMine});

  final String userId;
  final bool isMine;

  Future<void> _remove(BuildContext context, WidgetRef ref, PortfolioItem item) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(portfolioRepositoryProvider);
    final undo = undoSnackBar(context, l10n.portfolioRemoved, () async {
      await repository.add(kind: item.kind, title: item.title, detail: item.detail, year: item.year);
      ref.invalidate(portfolioProvider(userId));
    });
    try {
      await repository.remove(item.id);
      ref.invalidate(portfolioProvider(userId));
      messenger.showSnackBar(undo);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final portfolio = ref.watch(portfolioProvider(userId));
    final items = portfolio.value?.items ?? const <PortfolioItem>[];
    // Others see nothing when the portfolio is empty; the owner sees the Add button.
    if (!isMine && items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.portfolio, style: theme.textTheme.titleMedium),
        for (final item in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(item.kind == PortfolioKind.project ? Icons.apartment : Icons.emoji_events_outlined),
            title: Text(item.title),
            subtitle: switch ([?item.year?.toString(), ?item.detail]) {
              final parts when parts.isEmpty => null,
              final parts => Text(parts.join(' · ')),
            },
            trailing: isMine
                ? IconButton(
                    tooltip: l10n.removeFromPortfolio,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(context, ref, item),
                  )
                : null,
          ),
        if (portfolio.value?.loadMoreError case final error?)
          TextButton(
            onPressed: ref.read(portfolioProvider(userId).notifier).loadMore,
            child: Text('${friendlyErrorMessage(error, l10n)} ${l10n.tryAgain}'),
          )
        else if (portfolio.value?.hasMore == true)
          TextButton(onPressed: ref.read(portfolioProvider(userId).notifier).loadMore, child: Text(l10n.showMore)),
        if (portfolio.hasError && portfolio.value == null) Text(friendlyErrorMessage(portfolio.error!, l10n)),
        if (isMine)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _showAddSheet(context, ref),
              icon: const Icon(Icons.add),
              label: Text(l10n.addToPortfolio),
            ),
          ),
      ],
    );
  }

  Future<void> _showAddSheet(BuildContext context, WidgetRef ref) async {
    final added = await showAppSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _AddPortfolioItemSheet(),
    );
    if (added == true) ref.invalidate(portfolioProvider(userId));
  }
}

/// Project or achievement, a title, and optionally the year and a line about it.
class _AddPortfolioItemSheet extends ConsumerStatefulWidget {
  const _AddPortfolioItemSheet();

  @override
  ConsumerState<_AddPortfolioItemSheet> createState() => _AddPortfolioItemSheetState();
}

class _AddPortfolioItemSheetState extends ConsumerState<_AddPortfolioItemSheet> {
  final _title = TextEditingController();
  final _detail = TextEditingController();
  final _year = TextEditingController();
  PortfolioKind _kind = PortfolioKind.project;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _detail.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    final year = int.tryParse(_year.text);
    if (title.isEmpty || (_year.text.isNotEmpty && (year == null || year < 1980 || year > 2100))) {
      setState(() => _error = l10n.portfolioInvalid);
      return;
    }
    setState(() => _saving = true);
    try {
      final detail = _detail.text.trim();
      await ref
          .read(portfolioRepositoryProvider)
          .add(kind: _kind, title: title, detail: detail.isEmpty ? null : detail, year: year);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x4 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<PortfolioKind>(
              segments: [
                ButtonSegment(
                  value: PortfolioKind.project,
                  icon: const Icon(Icons.apartment),
                  label: Text(l10n.portfolioProject),
                ),
                ButtonSegment(
                  value: PortfolioKind.achievement,
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: Text(l10n.portfolioAchievement),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (kinds) => setState(() => _kind = kinds.single),
            ),
            const SizedBox(height: Spacing.x3),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: l10n.portfolioTitleLabel),
              inputFormatters: const [CodePointLimitFormatter(120)],
            ),
            const SizedBox(height: Spacing.x3),
            TextField(
              controller: _year,
              decoration: InputDecoration(labelText: l10n.portfolioYearLabel),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
            ),
            const SizedBox(height: Spacing.x3),
            TextField(
              controller: _detail,
              decoration: InputDecoration(labelText: l10n.portfolioDetailLabel),
              inputFormatters: const [CodePointLimitFormatter(500)],
              maxLines: 3,
              minLines: 1,
            ),
            if (_error case final error?) ...[
              const SizedBox(height: Spacing.x2),
              Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: Spacing.x4),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.addToPortfolio),
            ),
          ],
        ),
      ),
    );
  }
}
