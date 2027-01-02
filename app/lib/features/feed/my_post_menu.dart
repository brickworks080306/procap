import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/widgets/app_sheet.dart';
import '../../core/widgets/undo_snack_bar.dart';
import '../../l10n/app_localizations.dart';
import 'edit_post_sheet.dart';
import 'feed_repository.dart';
import 'photo_feed_controller.dart';
import 'post.dart';

/// The "⋯" sheet on the reader's own post, like Instagram's: Edit, Archive and Delete; in the archive, Show on profile
/// and Delete. [remove] takes the post off the list it is shown in and returns what puts it back; [edited] shows the
/// saved text there.
Future<void> showMyPostMenu(
  BuildContext context,
  WidgetRef ref, {
  required Post post,
  required void Function() Function() remove,
  required void Function(Post saved) edited,
  bool inArchive = false,
}) {
  final l10n = AppLocalizations.of(context);
  final error = Theme.of(context).colorScheme.error;
  final repository = ref.read(feedRepositoryProvider);
  final container = ProviderScope.containerOf(context, listen: false);
  void choose(BuildContext sheetContext, void Function() action) {
    Navigator.of(sheetContext).pop();
    action();
  }

  return showAppSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (inArchive)
            ListTile(
              leading: const Icon(Icons.unarchive_outlined),
              title: Text(l10n.showOnProfile),
              onTap: () => choose(sheetContext, () => _showOnProfile(context, repository, container, post, remove)),
            )
          else ...[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.editPost),
              onTap: () => choose(sheetContext, () => _edit(context, post, edited)),
            ),
            ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: Text(l10n.archivePost),
              onTap: () => choose(
                sheetContext,
                () => _takeOff(context, container, remove, l10n.postArchived, () => repository.archivePost(post.id)),
              ),
            ),
          ],
          ListTile(
            leading: Icon(Icons.delete_outline, color: error),
            title: Text(l10n.deletePost, style: TextStyle(color: error)),
            onTap: () => choose(
              sheetContext,
              () => _takeOff(context, container, remove, l10n.postDeleted, () => repository.deletePost(post.id)),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<void> _edit(BuildContext context, Post post, void Function(Post saved) edited) async {
  final saved = await showEditPostSheet(context, post);
  if (saved != null) edited(saved);
}

/// Archive or Delete: off the screen at once, with Undo; the server hears of it once the Undo bar has gone.
void _takeOff(
  BuildContext context,
  ProviderContainer container,
  void Function() Function() remove,
  String message,
  Future<void> Function() send,
) {
  void Function() putBack = () {};
  sendAfterUndo(
    context,
    message,
    onHide: () => putBack = remove(),
    onRestore: () => putBack(),
    send: () async {
      await send();
      _refreshOtherLists(container);
    },
  );
}

Future<void> _showOnProfile(
  BuildContext context,
  FeedRepository repository,
  ProviderContainer container,
  Post post,
  void Function() Function() remove,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final putBack = remove();
  try {
    await repository.restorePost(post.id);
    _refreshOtherLists(container);
    messenger.showSnackBar(SnackBar(content: Text(l10n.postBackOnProfile)));
  } catch (error) {
    putBack();
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(error, l10n))));
  }
}

/// The reader's profile grids and archive may be open behind this screen; they load again so the post is where it
/// now belongs. Lists not open are not loaded.
void _refreshOtherLists(ProviderContainer container) {
  container
    ..invalidate(photoFeedProvider)
    ..invalidate(archivedPostsProvider);
}
