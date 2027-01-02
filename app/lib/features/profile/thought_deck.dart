import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/paged_list.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../l10n/app_localizations.dart';
import '../feed/boost_post_sheet.dart';
import '../feed/post.dart';

/// How far a card must be pulled down (or up) to show the next older (or newer) thought.
const _swipeDistance = 70.0;

final _moveButtonStyle = OutlinedButton.styleFrom(minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: Spacing.x2));

/// Your thoughts on your profile, as the design: a big "Thoughts" heading, then one card at a time on a stack, the
/// newest on top. Swipe the card down for older thoughts and up for newer ones, or switch to a plain list.
class ThoughtDeck extends StatefulWidget {
  const ThoughtDeck({super.key, required this.thoughts, required this.onLoadMore, required this.onEdit});

  final PagedList<Post> thoughts;
  final VoidCallback onLoadMore;

  /// The pencil on the top card: change that thought's text.
  /// Null on someone else's profile: no Edit, Boost or Create.
  final ValueChanged<Post>? onEdit;

  @override
  State<ThoughtDeck> createState() => _ThoughtDeckState();
}

class _ThoughtDeckState extends State<ThoughtDeck> {
  int _current = 0;
  double _drag = 0;
  bool _dragging = false;
  bool _asList = false;

  List<Post> get _items => widget.thoughts.items;

  void _show(int index) {
    if (index < 0 || index >= _items.length) return;
    setState(() => _current = index);
    // Fetch the next page while there is still a card left to read.
    if (index >= _items.length - 2 && widget.thoughts.hasMore) widget.onLoadMore();
  }

  void _endDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final next = _drag > _swipeDistance || velocity > 800
        ? _current + 1
        : _drag < -_swipeDistance || velocity < -800
            ? _current - 1
            : _current;
    setState(() {
      _drag = 0;
      _dragging = false;
    });
    _show(next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = ProcapColors.of(context);
    final mono = TextStyle(fontFamily: procapMono, fontSize: 11.5, color: colors.onTileMuted);
    final more = widget.thoughts.hasMore ? '+' : '';
    _current = _current.clamp(0, _items.length - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.x4),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.profileThoughts, style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -1.2)),
              ),
              Align(
                alignment: Alignment.centerRight,
                // A small square beside the big heading, as in the design; its name is kept for screen readers.
                child: IconButton.outlined(
                  tooltip: _asList ? l10n.thoughtsAsCards : l10n.thoughtsAsList,
                  style: IconButton.styleFrom(
                    minimumSize: const Size.square(52),
                    foregroundColor: theme.colorScheme.onSurface,
                    backgroundColor: colors.tile,
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => setState(() => _asList = !_asList),
                  icon: Icon(_asList ? Icons.style_outlined : Icons.format_list_bulleted, size: 22),
                ),
              ),
            ],
          ),
          Text(l10n.thoughtsSummary(_items.length, more, _date(_items.first, l10n)), style: mono),
          const SizedBox(height: Spacing.x3),
          if (_asList) ..._list(l10n, mono) else ..._deck(l10n, mono),
          if (widget.onEdit != null) ...[
            const SizedBox(height: Spacing.x4),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: Spacing.x6),
                backgroundColor: colors.tile,
                foregroundColor: colors.onTile,
                side: BorderSide(color: colors.onTileMuted.withValues(alpha: 0.5), width: 3),
                shape: const StadiumBorder(),
                textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              onPressed: () => context.push('/profile/new-post'),
              icon: const Icon(Icons.add),
              label: Text(l10n.thoughtsCreate),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _deck(AppLocalizations l10n, TextStyle mono) {
    final last = _current == _items.length - 1;
    final hint = last && !widget.thoughts.hasMore
        ? l10n.thoughtsOldest
        : _current == 0
            ? l10n.thoughtsSwipeHint
            : l10n.thoughtsSwipeBoth;
    return [
      // Buttons as well as the swipe: people did not find the older thoughts by swiping.
      Row(
        spacing: Spacing.x2,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              style: _moveButtonStyle,
              onPressed: last ? null : () => _show(_current + 1),
              icon: const Icon(Icons.arrow_downward),
              label: Text(l10n.thoughtOlder, textAlign: TextAlign.center),
            ),
          ),
          Expanded(
            child: OutlinedButton.icon(
              style: _moveButtonStyle,
              onPressed: _current == 0 ? null : () => _show(_current - 1),
              icon: const Icon(Icons.arrow_upward),
              label: Text(l10n.thoughtNewer, textAlign: TextAlign.center),
            ),
          ),
        ],
      ),
      Semantics(
        customSemanticsActions: {
          if (_current + 1 < _items.length) CustomSemanticsAction(label: l10n.thoughtOlder): () => _show(_current + 1),
          if (_current > 0) CustomSemanticsAction(label: l10n.thoughtNewer): () => _show(_current - 1),
        },
        child: GestureDetector(
          onVerticalDragStart: (_) => setState(() => _dragging = true),
          onVerticalDragUpdate: (details) => setState(() => _drag += details.primaryDelta ?? 0),
          onVerticalDragEnd: _endDrag,
          child: Padding(
            // Room above the top card for the two behind it to peek out.
            padding: const EdgeInsets.only(top: 52),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Farthest first, so the top card paints last. The one just read stays a moment to slide away. With
                // fewer thoughts left than the stack shows, blank cards fill in behind, so it always looks like a stack.
                for (var offset = 2; offset >= -1; offset--)
                  if (_current + offset >= 0 && _current + offset < _items.length)
                    _card(_items[_current + offset], offset, l10n, mono)
                  else if (offset > 0)
                    Positioned.fill(child: IgnorePointer(child: _behind(offset, const _BlankCard()))),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: Spacing.x3),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: Spacing.x2,
        children: [
          Flexible(child: Text('$hint · ${l10n.thoughtsPosition(_current + 1, '${_items.length}${widget.thoughts.hasMore ? '+' : ''}')}', style: mono)),
        ],
      ),
    ];
  }

  /// One card on the stack: [offset] 0 is on top, 1 and 2 peek out behind it, -1 has just been swiped away.
  Widget _card(Post post, int offset, AppLocalizations l10n, TextStyle mono) {
    final top = offset == 0;
    final transform = switch (offset) {
      0 => Matrix4.translationValues(0, _drag > 0 ? _drag : _drag * 0.35, 0)..rotateZ(_drag > 0 ? _drag * 0.00025 : 0),
      < 0 => Matrix4.translationValues(0, 600, 0)..rotateZ(0.07),
      _ => _behindTransform(offset),
    };
    final card = AnimatedContainer(
      duration: top && _dragging ? Duration.zero : const Duration(milliseconds: 350),
      curve: const Cubic(0.3, 0.7, 0.2, 1),
      transform: transform,
      transformAlignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: offset < 0 ? 0 : 1,
        child: ExcludeSemantics(excluding: !top, child: _ThoughtCard(
          post: post,
          faded: !top,
          date: _date(post, l10n),
          mono: mono,
          onEdit: top && widget.onEdit != null ? () => widget.onEdit!(post) : null,
        )),
      ),
    );
    // Only the top card sets the stack's height and takes touches; the others are drawn behind it.
    return top ? card : Positioned.fill(child: IgnorePointer(child: card));
  }

  /// Where a card [offset] places behind the top one sits: a little higher and smaller each.
  static Matrix4 _behindTransform(int offset) =>
      Matrix4.translationValues(0, -26.0 * offset, 0)..scaleByDouble(1 - 0.06 * offset, 1 - 0.06 * offset, 1, 1);

  Widget _behind(int offset, Widget child) => AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        transform: _behindTransform(offset),
        transformAlignment: Alignment.topCenter,
        child: child,
      );

  List<Widget> _list(AppLocalizations l10n, TextStyle mono) => [
        for (final (index, post) in _items.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: Spacing.x2),
            child: Material(
              color: ProcapColors.of(context).tile,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: index == _current ? ProcapColors.of(context).onTile : Theme.of(context).colorScheme.outlineVariant),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() {
                  _asList = false;
                  _show(index);
                }),
                child: Padding(
                  padding: const EdgeInsets.all(Spacing.x3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_label(post, l10n)} · ${_date(post, l10n)}', style: mono),
                      const SizedBox(height: 2),
                      Text(_split(post).headline, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        LoadMoreFooter(hasMore: widget.thoughts.hasMore, error: widget.thoughts.loadMoreError, onLoadMore: widget.onLoadMore),
      ];

  String _date(Post post, AppLocalizations l10n) => [
        DateFormat('d MMM y', l10n.localeName).format(post.createdAt.toLocal()),
        if (post.editedAt != null) l10n.editedLabel,
      ].join(' · ');
}

/// The small heading on a thought: its first hashtag, or just "Thought".
String _label(Post post, AppLocalizations l10n) => post.tags.isEmpty ? l10n.thoughtLabel : '#${post.tags.first}';

/// A thought's first sentence as its big headline, the rest under it.
({String headline, String rest}) _split(Post post) {
  final body = (post.body ?? '').trim();
  final end = RegExp(r'[.!?।](\s|$)').firstMatch(body);
  if (end == null || end.end >= body.length) return (headline: body, rest: '');
  return (headline: body.substring(0, end.start + 1), rest: body.substring(end.end).trim());
}

/// An empty card behind the top one, for the stack's look when few thoughts are left.
/// A card in the stack, with its edge and shadow.
ShapeDecoration _cardDecoration(BuildContext context) => ShapeDecoration(
      color: ProcapColors.of(context).tile,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
      shadows: const [BoxShadow(color: Color(0x380A1A40), blurRadius: 22, offset: Offset(0, 8), spreadRadius: -6)],
    );

class _BlankCard extends StatelessWidget {
  const _BlankCard();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: _cardDecoration(context),
      );
}

class _ThoughtCard extends StatelessWidget {
  const _ThoughtCard({required this.post, required this.faded, required this.date, required this.mono, required this.onEdit});

  final Post post;
  final bool faded;
  final String date;
  final TextStyle mono;

  /// Set on the top card only.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ProcapColors.of(context);
    final (:headline, :rest) = _split(post);
    final onEdit = this.onEdit;
    return DecoratedBox(
      decoration: _cardDecoration(context),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: faded ? 0.3 : 1,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.x4 + 4, Spacing.x4 + 4, Spacing.x4 + 4, Spacing.x6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_label(post, l10n), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: colors.onTile)),
                        const SizedBox(height: 4),
                        Text(date, style: mono.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                  // The design's round pencil, as Instagram's edit; its name is read out and shown on long-press.
                  if (onEdit != null)
                    IconButton.outlined(
                      tooltip: l10n.editPost,
                      onPressed: onEdit,
                      style: IconButton.styleFrom(minimumSize: const Size.square(48), side: BorderSide(color: colors.onTileMuted.withValues(alpha: 0.5))),
                      icon: Icon(Icons.edit_outlined, color: colors.onTile),
                    ),
                ],
              ),
              const SizedBox(height: Spacing.x4),
              Text(headline, style: TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: colors.onTile)),
              if (rest.isNotEmpty) ...[
                const SizedBox(height: Spacing.x2),
                Text(rest, style: TextStyle(fontSize: 16.5, height: 1.5, color: colors.onTileMuted)),
              ],
              if (onEdit != null) OwnPostButtons(post: post),
            ],
          ),
        ),
      ),
    );
  }
}
