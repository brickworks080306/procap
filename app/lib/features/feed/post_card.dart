import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/event_logger.dart';
import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../companies/company_screen.dart';
import '../insights/insights_repository.dart';
import '../levels/person_level.dart';
import '../moderation/report_repository.dart';
import '../moderation/report_sheet.dart';
import '../profile/profile_providers.dart';
import '../sharing/share_link.dart';
import '../verification/verified_name.dart';
import 'boost_post_sheet.dart';
import 'feed_controller.dart';
import 'feed_repository.dart';
import 'live_post_counts.dart';
import 'my_post_menu.dart';
import 'photo_feed_controller.dart';
import 'post.dart';
import 'post_photos.dart';
import 'share_post_sheet.dart';
import '../../core/widgets/app_sheet.dart';

/// One post in the feed: author photo and name (tap to open their profile), when it was posted, the text and photos,
/// then the like, comment, share and save icons and the counts.
class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.post, required this.feedTag, this.list, this.inArchive = false});

  final Post post;

  /// Which list the post is in (see [feedProvider]), so a like updates that list.
  final String? feedTag;

  /// Set for a list outside the feed (a profile's thoughts, Saved): likes update it instead, and the post gets a
  /// Save button.
  final PostListController Function(WidgetRef ref)? list;

  /// Shown in the reader's archive: its "⋯" offers Show on profile instead of Edit and Archive.
  final bool inArchive;

  @override
  Widget build(BuildContext context) {
    final colors = ProcapColors.of(context);
    final thought = post.photos.isEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x3),
      child: DecoratedBox(
        decoration: postCardDecoration(context),
        child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x2, Spacing.x3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PostHeader(post: post, feedTag: feedTag, list: list, inArchive: inArchive),
              if (post.body case final body?) ...[
                if (thought)
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.only(top: Spacing.x3),
                      child: Text(
                        '“',
                        style: TextStyle(
                          fontSize: 46,
                          height: 0.8,
                          fontWeight: FontWeight.w800,
                          color: colors.highlight,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(height: Spacing.x3),
                Padding(
                  padding: const EdgeInsets.only(right: Spacing.x2),
                  child: _PostText(body: body, tags: post.tags, large: thought),
                ),
              ],
              if (post.photos.isNotEmpty) ...[
                const SizedBox(height: Spacing.x3),
                Padding(
                  padding: const EdgeInsets.only(right: Spacing.x2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: PostPhotoGrid(photos: post.photos),
                  ),
                ),
              ],
              _PostActions(post: post, feedTag: feedTag, list: list),
              if (post.boostId != null && post.companyId != null) _InterestButton(post: post),
              OwnPostButtons(post: post),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

/// A post's top row: the author's photo and name (tap to open their profile), or for a company post the company's
/// logo and name (tap to open its page) with "Sponsored" on a boosted post, as on Facebook; then the "⋯" button.
class _PostHeader extends ConsumerWidget {
  const _PostHeader({required this.post, required this.feedTag, required this.list, required this.inArchive});

  final Post post;
  final String? feedTag;
  final PostListController Function(WidgetRef ref)? list;
  final bool inArchive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final nameStyle = TextStyle(fontSize: 15.5, height: 1.25, fontWeight: FontWeight.w600, color: colors.onTile);
    final companyId = post.companyId;
    final when = [
      postTimeLabel(post.createdAt, DateTime.now(), l10n, locale),
      if (post.editedAt != null) l10n.editedLabel,
    ];
    final subtitle = switch ((companyId, post.boostId)) {
      (_, _?) => [l10n.sponsoredLabel],
      (_?, null) => when,
      _ => [
          if (post.authorHeadline case final headline? when headline.trim().isNotEmpty) headline.trim(),
          ...when,
        ],
    };
    void open() {
      if (companyId == null) {
        context.push('/home/people/${post.authorId}');
        return;
      }
      // Counting the tap must never stand in the way of opening the page.
      if (post.boostId case final boostId?) ref.read(feedRepositoryProvider).recordBoostClick(boostId).ignore();
      context.push('/home/companies/$companyId');
    }

    return InkWell(
      borderRadius: BorderRadius.circular(Radii.element),
      onTap: open,
      child: Row(
        children: [
          if (companyId != null)
            CompanyLogo(logoUrl: post.companyLogoUrl, radius: 21)
          else
            LevelPhoto(personId: post.authorId, name: post.authorName, photoPath: post.authorPhotoPath, size: 42),
          const SizedBox(width: Spacing.x3 - 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (companyId != null)
                  Text(post.companyName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: nameStyle)
                else
                  Wrap(
                    spacing: Spacing.x2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      VerifiedName(post.authorName, verified: post.authorVerified, style: nameStyle),
                      if (post.followedByMe) _FollowingChip(label: l10n.followingLabel),
                    ],
                  ),
                Text(
                  subtitle.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: procapMono, fontSize: 11.5, color: colors.onTileMuted),
                ),
              ],
            ),
          ),
          _PostMoreButton(post: post, feedTag: feedTag, list: list, inArchive: inArchive),
        ],
      ),
    );
  }
}

/// A boosted post's one action: "I'm interested" lets the company see the reader's name and city and contact them.
/// Undo takes it back.
class _InterestButton extends ConsumerWidget {
  const _InterestButton({required this.post});

  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(feedProvider(null).notifier);
    Future<void> answer({required bool interested}) async {
      final messenger = ScaffoldMessenger.of(context);
      final sent = undoSnackBar(context, l10n.boostInterestSentTo(post.companyName ?? ''), () => answer(interested: false));
      try {
        await controller.setInterest(post.id, interested: interested);
        if (interested) messenger..hideCurrentSnackBar()..showSnackBar(sent);
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x2, right: Spacing.x2),
      child: post.interested
          ? OutlinedButton.icon(onPressed: null, icon: const Icon(Icons.check), label: Text(l10n.boostInterestSent))
          : FilledButton.tonalIcon(
              onPressed: () => answer(interested: true),
              icon: const Icon(Icons.waving_hand_outlined),
              label: Text(l10n.boostInterested),
            ),
    );
  }
}

/// The design's small outlined "Following" tag next to the author's name.
class _FollowingChip extends StatelessWidget {
  const _FollowingChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProcapColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: colors.onTileMuted.withValues(alpha: 0.5))),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: colors.onTileMuted),
      ),
    );
  }
}

/// The "⋯" button at the top right of a post, like Facebook's: on someone else's post it reports the post; on your
/// own it offers Edit, Archive and Delete, as Instagram's.
class _PostMoreButton extends ConsumerWidget {
  const _PostMoreButton({required this.post, required this.feedTag, required this.list, required this.inArchive});

  final Post post;
  final String? feedTag;
  final PostListController Function(WidgetRef ref)? list;
  final bool inArchive;

  void _showMine(BuildContext context, WidgetRef ref) {
    final list = this.list?.call(ref);
    final feed = ref.read(feedProvider(feedTag).notifier);
    showMyPostMenu(
      context,
      ref,
      post: post,
      inArchive: inArchive,
      remove: () => list == null ? feed.hidePost(post.id) : list.removeWhere((item) => item.id == post.id),
      edited: (saved) => list == null ? feed.postEdited(saved) : list.postEdited(saved),
    );
  }

  /// Takes the post off the feed at once, with Undo; the ranking hears of it only once the Undo bar has gone.
  void _notInterested(BuildContext context, WidgetRef ref) {
    final undo = ref.read(feedProvider(feedTag).notifier).hidePost(post.id);
    final events = ref.read(eventLoggerProvider);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger
        .showSnackBar(undoSnackBar(context, AppLocalizations.of(context).postHiddenFewerLikeThis, undo))
        .closed
        .then((reason) {
          if (reason != SnackBarClosedReason.action) events.log('hide', subjectType: 'post', subjectId: post.id);
        });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = post.authorId == ref.watch(authServiceProvider).currentUserId;
    return IconButton(
      tooltip: l10n.moreOptions,
      icon: const Icon(Icons.more_horiz),
      onPressed: () {
        // Off a feed (a profile's posts, Saved), "Not interested" has nothing to take away: straight to Report.
        if (!mine && list != null) {
          showReportSheet(context, ref, ReportSubject.post, post.id);
          return;
        }
        if (!mine) {
          showAppSheet<void>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.visibility_off_outlined),
                    title: Text(l10n.notInterested),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _notInterested(context, ref);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.flag_outlined),
                    title: Text(l10n.reportPost),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      showReportSheet(context, ref, ReportSubject.post, post.id);
                    },
                  ),
                ],
              ),
            ),
          );
          return;
        }
        _showMine(context, ref);
      },
    );
  }
}

/// The post's text, with its hashtags tappable, like Facebook and Instagram.
class _PostText extends StatefulWidget {
  const _PostText({required this.body, required this.tags, this.large = false});

  final String body;
  final List<String> tags;

  /// A thought (text only): the design's big quote text.
  final bool large;

  @override
  State<_PostText> createState() => _PostTextState();
}

class _PostTextState extends State<_PostText> {
  List<({String text, String? tag})> _segments = [];
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    _split();
  }

  @override
  void didUpdateWidget(_PostText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.body != widget.body || oldWidget.tags != widget.tags) _split();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _split() {
    _disposeRecognizers();
    _segments = hashtagSegments(widget.body, widget.tags);
    for (final segment in _segments) {
      final tag = segment.tag;
      if (tag != null) _recognizers.add(TapGestureRecognizer()..onTap = () => openTag(context, tag));
    }
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ProcapColors.of(context);
    final tagStyle = TextStyle(color: colors.onTileMuted, fontWeight: FontWeight.w700);
    final recognizers = _recognizers.iterator;
    return Text.rich(
      TextSpan(
        children: [
          for (final segment in _segments)
            segment.tag == null
                ? TextSpan(text: segment.text)
                : TextSpan(text: segment.text, style: tagStyle, recognizer: (recognizers..moveNext()).current),
        ],
      ),
      style: widget.large
          ? TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w600, color: colors.onTile)
          : TextStyle(fontSize: 16, height: 1.45, color: colors.onTile),
    );
  }
}

/// [body] split into plain text and the hashtags the server found in it ([tags]: lower case, without #).
/// Only the tag itself is a link: in "#jaipur's", "'s" stays plain, as the server stops the tag there.
List<({String text, String? tag})> hashtagSegments(String body, List<String> tags) {
  if (tags.isEmpty) return [(text: body, tag: null)];
  final segments = <({String text, String? tag})>[];
  var plainStart = 0;
  for (final match in _hashtag.allMatches(body)) {
    final tag = match[1]!.toLowerCase();
    if (!tags.contains(tag)) continue;
    if (match.start > plainStart) segments.add((text: body.substring(plainStart, match.start), tag: null));
    segments.add((text: match[0]!, tag: tag));
    plainStart = match.end;
  }
  if (plainStart < body.length) segments.add((text: body.substring(plainStart), tag: null));
  return segments;
}

/// '#' and the letters, digits, marks and underscores after it: the same rule as private.extract_hashtags on the
/// server (no spaces, no punctuation or symbols except _), so the app links exactly the tags the server saved.
final _hashtag = RegExp(r'#((?:[^\s\p{P}\p{S}]|_)+)', unicode: true);

/// Opens the page of posts with [tag].
void openTag(BuildContext context, String tag) => context.push('/home/tags/${Uri.encodeComponent(tag)}');

/// The like, comment, share and save icons, like Instagram, then "12 likes · 3 comments".
class _PostActions extends ConsumerWidget {
  const _PostActions({required this.post, required this.feedTag, required this.list});

  final Post post;
  final String? feedTag;
  final PostListController Function(WidgetRef ref)? list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void openComments() {
      final path = '/home/posts/${post.id}/comments';
      final tag = feedTag;
      context.push(tag == null ? path : '$path?tag=${Uri.encodeQueryComponent(tag)}');
    }

    Future<void> run(Future<void> Function() change) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await change();
      } catch (error) {
        messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
      }
    }

    final list = this.list;
    // Counts change live while the post is on screen, like Facebook.
    ref.listen(livePostCountsProvider(post.id), (_, next) {
      final counts = next.value;
      if (counts == null) return;
      list == null ? ref.read(feedProvider(feedTag).notifier).countsChanged(post.id, counts) : list(ref).countsChanged(post.id, counts);
    });
    Future<void> toggleLike() => run(
      () => list == null ? ref.read(feedProvider(feedTag).notifier).toggleLike(post.id) : list(ref).toggleLike(post),
    );

    final counts = [
      if (post.likeCount > 0) l10n.likeCount(post.likeCount),
      if (post.commentCount > 0) l10n.commentCount(post.commentCount),
    ];
    final colors = ProcapColors.of(context);
    Future<void> toggleSave() => run(
      () => list == null ? ref.read(feedProvider(feedTag).notifier).toggleSave(post.id) : list(ref).toggleSave(post),
    );
    // Instagram's share sheet: send it to people in Messages or people you follow, or share to other apps.
    Future<void> share() {
      ref.read(eventLoggerProvider).log('share', subjectType: 'post', subjectId: post.id);
      // The owner's share count takes everyone's shares; the event (feed ranking) only those who allow it.
      ref.read(insightsRepositoryProvider).countPostShare(post.id).ignore();
      final link = switch (ref.read(myProfileProvider).value?.shareCode) {
        final code? => profileLink(code),
        null => publicWebUrl,
      };
      return showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) =>
            SharePostSheet(postId: post.id, text: l10n.sharePostText(post.body ?? '', post.authorName, link)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Icons only, like Instagram: like, comment, share on the left, save on the right. Each has a spoken name.
        Row(
          children: [
            IconButton(
              tooltip: l10n.like,
              isSelected: post.likedByMe,
              color: colors.onTile,
              icon: const Icon(Icons.favorite_border),
              selectedIcon: const Icon(Icons.favorite, color: likeRed),
              onPressed: toggleLike,
            ),
            IconButton(
              tooltip: l10n.comment,
              color: colors.onTile,
              icon: const Icon(Icons.chat_bubble_outline),
              onPressed: openComments,
            ),
            IconButton(
              tooltip: l10n.sharePost,
              color: colors.onTile,
              icon: const Icon(Icons.send_outlined),
              onPressed: share,
            ),
            const Spacer(),
            IconButton(
              tooltip: post.savedByMe ? l10n.unsavePost : l10n.savePost,
              isSelected: post.savedByMe,
              color: colors.onTile,
              icon: const Icon(Icons.bookmark_border),
              selectedIcon: Icon(Icons.bookmark, color: colors.onTile),
              onPressed: toggleSave,
            ),
          ],
        ),
        if (counts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: Spacing.x3),
            child: Text(
              counts.join(' · '),
              style: TextStyle(fontFamily: procapMono, fontSize: 11.5, color: colors.onTileMuted),
            ),
          ),
      ],
    );
  }
}

/// A post's shape while the feed loads.
/// The post card's look: lit a little brighter at the top-left, a thin light rim, and a soft shadow under it, so each
/// post sits above the feed.
BoxDecoration postCardDecoration(BuildContext context) {
  final tile = ProcapColors.of(context).tile;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(22),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color.alphaBlend(Colors.white.withValues(alpha: dark ? 0.07 : 0.35), tile), tile],
    ),
    border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.08 : 0.6)),
    boxShadow: [
      BoxShadow(
        color: (dark ? Colors.black : procapNavy).withValues(alpha: dark ? 0.35 : 0.16),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

class PostCardSkeleton extends StatelessWidget {
  const PostCardSkeleton({super.key});

  // Same card, padding and photo shape as [PostCard] (most posts have one photo), so nothing jumps when posts arrive.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Spacing.x4, 0, Spacing.x4, Spacing.x3),
    child: DecoratedBox(
      decoration: postCardDecoration(context),
      child: const Padding(
        padding: EdgeInsets.fromLTRB(Spacing.x4, Spacing.x4, Spacing.x4, Spacing.x3),
        child: Skeleton(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SkeletonBox(width: 42, height: 42),
                  SizedBox(width: Spacing.x3 - 2),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 140, height: 16),
                      SizedBox(height: Spacing.x1),
                      SkeletonBox(width: 180, height: 12),
                    ],
                  ),
                ],
              ),
              SizedBox(height: Spacing.x3),
              SkeletonBox(height: 16),
              SizedBox(height: Spacing.x3),
              AspectRatio(
                aspectRatio: 4 / 3,
                child: SkeletonBox(height: double.infinity),
              ),
              SizedBox(height: 48),
            ],
          ),
        ),
      ),
    ),
  );
}

/// When a post was made, the way Facebook shows it: "Just now", "5 min ago", "3 hours ago", "2 days ago",
/// then the date once it is a week old (with the year only if it is not this year).
String postTimeLabel(DateTime createdAt, DateTime now, AppLocalizations l10n, String locale) {
  final age = now.difference(createdAt);
  if (age.inMinutes < 1) return l10n.postedJustNow;
  if (age.inHours < 1) return l10n.postedMinutesAgo(age.inMinutes);
  if (age.inDays < 1) return l10n.postedHoursAgo(age.inHours);
  if (age.inDays < 7) return l10n.postedDaysAgo(age.inDays);
  final local = createdAt.toLocal();
  final format = local.year == now.toLocal().year ? DateFormat.MMMd(locale) : DateFormat.yMMMd(locale);
  return format.format(local);
}
