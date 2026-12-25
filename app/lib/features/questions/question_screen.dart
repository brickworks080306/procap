import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/load_more_footer.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/emoji_button.dart';
import '../../l10n/app_localizations.dart';
import '../auth/auth_service.dart';
import '../profile/profile_photo.dart';
import 'qa_view.dart';
import 'question.dart';
import 'questions_providers.dart';
import 'questions_repository.dart';

/// A question with its answers, most upvoted first, and a box to answer at the bottom. The asker marks the answer
/// that solved it.
class QuestionScreen extends ConsumerWidget {
  const QuestionScreen({super.key, required this.questionId});

  final String questionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final question = ref.watch(questionProvider(questionId));
    final answers = ref.watch(answersProvider(questionId));
    final myId = ref.watch(authServiceProvider).currentUserId;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.question)),
      body: switch (question) {
        AsyncValue(:final value?) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(answersProvider(questionId));
                  await ref
                      .refresh(questionProvider(questionId).future)
                      .then((_) {}, onError: (_) {});
                },
                child: ListView(
                  padding: const EdgeInsets.all(Spacing.x4),
                  children: [
                    Text(
                      value.topic.label(l10n),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Spacing.x1),
                    Text(value.title, style: theme.textTheme.headlineSmall),
                    if (value.body case final body?) ...[
                      const SizedBox(height: Spacing.x2),
                      Text(body, style: theme.textTheme.bodyLarge),
                    ],
                    const SizedBox(height: Spacing.x2),
                    Row(
                      children: [
                        ProfileAvatar(
                          photoPath: value.authorPhotoPath,
                          radius: 14,
                        ),
                        const SizedBox(width: Spacing.x2),
                        Expanded(
                          child: Text(
                            value.authorName,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: Spacing.x8),
                    Text(
                      l10n.answerCount(value.answerCount),
                      style: theme.textTheme.titleMedium,
                    ),
                    ...switch (answers) {
                      AsyncValue(value: final page?) => [
                        for (final answer in page.items)
                          _AnswerTile(
                            answer: answer,
                            accepted: answer.id == value.acceptedAnswerId,
                            canAccept:
                                value.authorId == myId &&
                                answer.id != value.acceptedAnswerId,
                          ),
                        LoadMoreFooter(
                          hasMore: page.hasMore,
                          error: page.loadMoreError,
                          onLoadMore: ref
                              .read(answersProvider(questionId).notifier)
                              .loadMore,
                        ),
                      ],
                      AsyncValue(:final error?) => [
                        Text(friendlyErrorMessage(error, l10n)),
                      ],
                      _ => [const SkeletonList(rows: 2)],
                    },
                  ],
                ),
              ),
            ),
            _AnswerBox(questionId: questionId),
          ],
        ),
        AsyncValue(:final error?) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                friendlyErrorMessage(error, l10n),
                style: theme.textTheme.bodyLarge,
              ),
              TextButton(
                onPressed: () => ref.invalidate(questionProvider(questionId)),
                child: Text(l10n.tryAgain),
              ),
            ],
          ),
        ),
        _ => const Padding(
          padding: EdgeInsets.all(Spacing.x4),
          child: SkeletonList(rows: 3),
        ),
      },
    );
  }
}

class _AnswerTile extends ConsumerWidget {
  const _AnswerTile({
    required this.answer,
    required this.accepted,
    required this.canAccept,
  });

  final Answer answer;
  final bool accepted;
  final bool canAccept;

  void _showError(BuildContext context, Object error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          friendlyErrorMessage(error, AppLocalizations.of(context)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Spacing.x3),
      child: Card(
        shape: accepted
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.card),
                side: BorderSide(color: theme.colorScheme.primary, width: 2),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(Spacing.x4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (accepted)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Spacing.x2),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: Spacing.x1),
                            Text(
                              l10n.solved,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(answer.body, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: Spacing.x2),
                    Text(answer.authorName, style: theme.textTheme.bodySmall),
                    if (canAccept)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(l10n.markSolved),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(questionsRepositoryProvider)
                                  .acceptAnswer(answer.id);
                              ref.invalidate(
                                questionProvider(answer.questionId),
                              );
                            } catch (error) {
                              if (context.mounted) _showError(context, error);
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
              UpvoteButton(
                count: answer.upvoteCount,
                upvoted: answer.upvotedByMe,
                onPressed: () => ref
                    .read(answersProvider(answer.questionId).notifier)
                    .toggleUpvote(answer)
                    .catchError((Object error) {
                      if (context.mounted) _showError(context, error);
                    }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerBox extends ConsumerStatefulWidget {
  const _AnswerBox({required this.questionId});

  final String questionId;

  @override
  ConsumerState<_AnswerBox> createState() => _AnswerBoxState();
}

class _AnswerBoxState extends ConsumerState<_AnswerBox> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(answersProvider(widget.questionId).notifier).add(body);
      _controller.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorMessage(error, AppLocalizations.of(context)),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Spacing.x4,
          Spacing.x2,
          Spacing.x2,
          Spacing.x2,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                maxLength: 2000,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: l10n.writeAnswer,
                  hintMaxLines: 1,
                  counterText: '',
                  suffixIcon: EmojiButton(controller: _controller, maxLength: 2000),
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.postAnswer,
              icon: _sending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              onPressed: _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
