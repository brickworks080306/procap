import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../insights/post_insights_sheet.dart';
import '../profile/city.dart';
import '../profile/profile_providers.dart';
import 'boost_choice.dart';
import 'boosts_repository.dart';
import 'my_boosts_screen.dart';
import 'post.dart';

const boostDayChoices = [3, 7, 14];
const boostBudgetChoices = [10000, 50000, 100000];

/// What one view costs, as the database sets it for a new boost; the screen shows the views a budget buys.
const boostViewPricePaise = 10;

/// "Boost post" under the person's own post opens the Boost screen, at any level. The boost runs once a moderator
/// approves it.
Future<void> boostOwnPost(BuildContext context, WidgetRef ref, Post post) async {
  final sent = await Navigator.of(context, rootNavigator: true)
      .push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => _BoostPostScreen(post: post)));
  if (sent != true || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  ref.invalidate(myBoostsProvider);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(l10n.boostSent),
      action: SnackBarAction(label: l10n.myBoosts, onPressed: () => context.push('/profile/boosts')),
      persist: false,
    ));
}

/// "Insights" and "Boost post" right under the person's own post, as Instagram has them, so nobody hunts in a menu.
/// Nothing for someone else's post or a company post (boosted from the web dashboard); no Boost for a post already
/// shown as an ad.
class OwnPostButtons extends ConsumerWidget {
  const OwnPostButtons({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = post.authorId == ref.watch(authServiceProvider).currentUserId;
    if (!mine || post.companyId != null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x2),
      child: Row(
        spacing: Spacing.x2,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => showPostInsights(context, post.id),
              icon: const Icon(Icons.insights_outlined),
              label: Text(l10n.insights),
            ),
          ),
          if (post.boostId == null)
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => boostOwnPost(context, ref, post),
                icon: const Icon(Icons.campaign_outlined),
                label: Text(l10n.boostPost),
              ),
            ),
        ],
      ),
    );
  }
}

/// Three questions, each with a line saying what it changes, and the result at the top in one big number: how many
/// times the post will be shown, and how many a day. Money decides how many people; days decide how long.
class _BoostPostScreen extends ConsumerStatefulWidget {
  const _BoostPostScreen({required this.post});

  final Post post;

  @override
  ConsumerState<_BoostPostScreen> createState() => _BoostPostScreenState();
}

class _BoostPostScreenState extends ConsumerState<_BoostPostScreen> {
  bool _myCityOnly = true;
  int _days = boostDayChoices[1];
  int _budgetPaise = boostBudgetChoices[1];
  bool _sending = false;
  String? _error;

  Future<void> _send(City? myCity) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(boostsRepositoryProvider).boostPost(
            widget.post.id,
            cities: [if (_myCityOnly && myCity != null) myCity.name],
            days: _days,
            budgetPaise: _budgetPaise,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      // The database allows one waiting or running boost per post (boosts_one_active_per_post).
      final duplicate = error is PostgrestException && error.code == '23505';
      setState(() => _error = duplicate ? l10n.boostAlreadyRunning : friendlyErrorMessage(error, l10n));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final city = ref.watch(myProfileProvider).value?.city;
    // "My city" only for a city ProCap knows; otherwise the boost goes to every city.
    final myCity = city == null || city == City.other ? null : city;
    final number = NumberFormat.decimalPattern('en_IN');
    final rupees = NumberFormat.simpleCurrency(locale: 'en_IN', name: 'INR', decimalDigits: 0);
    int views(int paise) => paise ~/ boostViewPricePaise;
    int perDay(int days) => (views(_budgetPaise) / days).ceil();
    var step = 0;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.boostPost)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x6),
        children: [
          BoostEstimate(
            views: views(_budgetPaise),
            perDayLine: l10n.boostPerDay(number.format(perDay(_days)), _days),
            post: widget.post,
          ),
          if (myCity != null)
            BoostQuestion(
              step: ++step,
              title: l10n.boostWhoSees,
              hint: l10n.boostWhoSeesHint,
              choices: [
                BoostChoice(icon: Icons.location_on_outlined, title: myCity.label(l10n), subtitle: l10n.boostMyCityHint, selected: _myCityOnly, onTap: () => setState(() => _myCityOnly = true)),
                BoostChoice(icon: Icons.public, title: l10n.boostAllCities, subtitle: l10n.boostAllCitiesHint, selected: !_myCityOnly, onTap: () => setState(() => _myCityOnly = false)),
              ],
            ),
          BoostQuestion(
            step: ++step,
            title: l10n.boostHowLong,
            hint: l10n.boostHowLongHint,
            choices: [
              for (final days in boostDayChoices)
                BoostChoice(title: l10n.boostDays(days), subtitle: l10n.boostPerDayShort(number.format(perDay(days))), selected: days == _days, onTap: () => setState(() => _days = days)),
            ],
          ),
          BoostQuestion(
            step: ++step,
            title: l10n.boostBudget,
            hint: l10n.boostBudgetHint,
            choices: [
              for (final paise in boostBudgetChoices)
                BoostChoice(title: rupees.format(paise / 100), subtitle: l10n.boostTimes(number.format(views(paise))), selected: paise == _budgetPaise, onTap: () => setState(() => _budgetPaise = paise)),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x2, Spacing.x4, Spacing.x3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error case final error?)
                Padding(
                  padding: const EdgeInsets.only(bottom: Spacing.x2),
                  child: Text(error, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
                ),
              Text(l10n.boostReviewNote, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
              const SizedBox(height: Spacing.x2),
              FilledButton.icon(
                onPressed: _sending ? null : () => _send(myCity),
                icon: const Icon(Icons.campaign_outlined),
                label: Text(l10n.boostSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
