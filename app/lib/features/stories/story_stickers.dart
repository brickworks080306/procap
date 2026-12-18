import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import 'story_text.dart';

/// Ready-made labels for property stories, each with its own colour.
final storyBadges = <(String emoji, String Function(AppLocalizations) label, Color colour)>[
  ('🏠', (l10n) => l10n.stickerOpenHouse, procapIce),
  ('🔑', (l10n) => l10n.stickerSold, const Color(0xFFFF5A5A)),
  ('✨', (l10n) => l10n.stickerNewListing, const Color(0xFFF6C860)),
  ('📉', (l10n) => l10n.stickerPriceDrop, const Color(0xFF5ED39A)),
  ('🏢', (l10n) => l10n.stickerForRent, const Color(0xFF4A8CFF)),
  ('📍', (l10n) => l10n.stickerSiteVisit, const Color(0xFFB48CFF)),
  ('📞', (l10n) => l10n.stickerCallMe, const Color(0xFFFF7EB6)),
  ('✅', (l10n) => l10n.stickerReadyToMove, Colors.white),
];

/// The sticker sheet, like Instagram's: emoji on one tab, property labels on the other. Returns the picked one, to be
/// placed in the middle of the photo, or null when closed.
Future<StoryText?> pickStorySticker(BuildContext context) => showAppSheet<StoryText>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _StickerSheet(),
    );

class _StickerSheet extends StatelessWidget {
  const _StickerSheet();

  void _pick(BuildContext context, String text, StoryTextStyle style, Color colour) =>
      Navigator.pop(context, StoryText(text: text, style: style, colour: colour, centre: Offset.zero));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: SizedBox(
        height: 380,
        child: Column(
          children: [
            TabBar(tabs: [Tab(text: l10n.emoji), Tab(text: l10n.storyStickersTab)]),
            Expanded(
              child: TabBarView(
                children: [
                  GridView.extent(
                    maxCrossAxisExtent: 56,
                    padding: const EdgeInsets.all(Spacing.x3),
                    children: [
                      for (final emoji in pickableEmoji)
                        InkResponse(
                          onTap: () => _pick(context, emoji, StoryTextStyle.emoji, Colors.white),
                          child: Center(child: Text(emoji, style: const TextStyle(fontSize: 30))),
                        ),
                    ],
                  ),
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(Spacing.x4),
                    child: Wrap(
                      spacing: Spacing.x3,
                      runSpacing: Spacing.x3,
                      children: [
                        for (final (emoji, label, colour) in storyBadges)
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => _pick(context, '$emoji ${label(l10n)}', StoryTextStyle.strong, colour),
                            child: SizedBox(
                              height: 48,
                              child: FittedBox(
                                child: StoryTextView(text: '$emoji ${label(l10n)}', style: StoryTextStyle.strong, colour: colour),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
