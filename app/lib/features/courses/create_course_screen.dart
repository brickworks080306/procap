import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/friendly_error_message.dart';
import '../../core/photo_picker.dart';
import '../../core/random_uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/video_picker.dart';
import '../../l10n/app_localizations.dart';
import 'course_lesson_row.dart';
import 'courses_repository.dart';

/// The most lessons a course may have, as the server allows.
const maxLessons = 20;

/// The highest price, in rupees, as the server allows (₹50,000).
const maxPriceRupees = 50000;

/// The longest lesson, as the server allows. Longer than a tour, because teaching takes time.
const maxLessonLength = Duration(minutes: 5);

/// The most a lesson may weigh: the course-files bucket's limit, the largest file the free Supabase plan takes. A
/// 5-minute lesson at 480p usually fits; a heavier one is refused with "record a shorter one".
const maxLessonBytes = 50 * 1024 * 1024;

/// Opens [CreateCourseScreen]; once the course is sent, says it waits for approval and refreshes the creator's list.
Future<void> createCourse(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final sent = await Navigator.of(context, rootNavigator: true)
      .push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const CreateCourseScreen()));
  if (sent != true) return;
  messenger.showSnackBar(SnackBar(content: Text(l10n.courseSent)));
  ref.invalidate(myCoursesProvider);
}

/// A new course: cover photo, name, what people learn, price, and its video lessons. Sending uploads everything and
/// puts the course in the review queue; it shows in the app only once the ProCap team approves it. Returns true when
/// sent. A failed send keeps everything on screen for Try again.
class CreateCourseScreen extends ConsumerStatefulWidget {
  const CreateCourseScreen({super.key});

  @override
  ConsumerState<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends ConsumerState<CreateCourseScreen> {
  // One id for every try, so a retry finishes the same course instead of starting a second one.
  final _id = randomUuid();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController(text: '0');
  final List<({TextEditingController title, PickedVideo video})> _lessons = [];
  Uint8List? _cover;
  bool _addingLesson = false;
  bool _sending = false;
  Object? _error;

  @override
  void dispose() {
    for (final field in [_title, _description, _price, for (final lesson in _lessons) lesson.title]) {
      field.dispose();
    }
    super.dispose();
  }

  int? get _priceRupees => int.tryParse(_price.text.trim());

  bool get _ready =>
      _cover != null &&
      _title.text.trim().length >= 3 &&
      _description.text.trim().isNotEmpty &&
      (_priceRupees ?? -1) >= 0 &&
      (_priceRupees ?? 0) <= maxPriceRupees &&
      _lessons.isNotEmpty &&
      _lessons.every((lesson) => lesson.title.text.trim().isNotEmpty);

  Future<void> _pickCover() async {
    try {
      final photo = await pickPhoto(context, maxDimension: 1280);
      if (photo != null && mounted) setState(() => _cover = photo);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _addLesson() async {
    final source = await chooseVideoSource(context);
    if (source == null || !mounted) return;
    setState(() {
      _addingLesson = true;
      _error = null;
    });
    try {
      final video = await ref.read(videoPickerProvider).pick(source, maxLength: maxLessonLength, maxBytes: maxLessonBytes);
      if (video != null && mounted) setState(() => _lessons.add((title: TextEditingController(), video: video)));
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _addingLesson = false);
    }
  }

  void _removeLesson(int index) => setState(() => _lessons.removeAt(index).title.dispose());

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(coursesRepositoryProvider).submit(
            id: _id,
            title: _title.text.trim(),
            description: _description.text.trim(),
            pricePaise: _priceRupees! * 100,
            cover: _cover!,
            lessons: [for (final lesson in _lessons) NewLesson(title: lesson.title.text.trim(), video: lesson.video)],
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = _error;
    final busy = _sending || _addingLesson;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.newCourseTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(Spacing.x4),
                children: [
                  _CoverPicker(cover: _cover, onTap: busy ? null : _pickCover),
                  const SizedBox(height: Spacing.x4),
                  TextField(
                    controller: _title,
                    enabled: !_sending,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: l10n.courseNameLabel, prefixIcon: const Icon(Icons.school_outlined)),
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(
                    controller: _description,
                    enabled: !_sending,
                    maxLength: 2000,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: l10n.courseAboutLabel, alignLabelWithHint: true),
                    onChanged: (_) => setState(() {}),
                  ),
                  TextField(
                    controller: _price,
                    enabled: !_sending,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
                    decoration: InputDecoration(
                      labelText: l10n.coursePriceLabel,
                      prefixText: '₹ ',
                      helperText: l10n.coursePriceHelper,
                      errorText: (_priceRupees ?? 0) > maxPriceRupees ? l10n.coursePriceTooHigh : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: Spacing.x6),
                  Text(l10n.courseLessonsHeading, style: theme.textTheme.titleMedium),
                  const SizedBox(height: Spacing.x1),
                  Text(l10n.courseLessonsHint, style: theme.textTheme.bodySmall),
                  const SizedBox(height: Spacing.x3),
                  for (final (index, lesson) in _lessons.indexed)
                    CourseLessonRow(
                      number: index + 1,
                      title: lesson.title,
                      length: lesson.video.length,
                      enabled: !_sending,
                      onChanged: () => setState(() {}),
                      onRemove: () => _removeLesson(index),
                    ),
                  if (_lessons.length < maxLessons)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      onPressed: busy ? null : _addLesson,
                      icon: _addingLesson
                          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.video_call_outlined),
                      label: Text(_addingLesson ? l10n.coursePreparingVideo : l10n.courseAddLesson),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.x4),
              child: Column(
                spacing: Spacing.x2,
                children: [
                  if (error != null)
                    Text(
                      error is VideoTooLongException
                          ? l10n.courseLessonTooLong
                          : videoProblemMessage(error, l10n) ?? friendlyErrorMessage(error, l10n),
                      style: TextStyle(color: theme.colorScheme.error),
                    )
                  else if (!_ready)
                    Text(l10n.courseNotReady, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                    onPressed: _ready && !busy ? _send : null,
                    icon: _sending
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_outlined),
                    label: Text(_sending ? l10n.courseSending : l10n.courseSend),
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

/// The cover: a wide tile that asks for a photo, then shows it, tappable to change it.
class _CoverPicker extends StatelessWidget {
  const _CoverPicker({required this.cover, required this.onTap});

  final Uint8List? cover;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photo = cover;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).courseCoverAdd,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: photo != null
                ? Image.memory(photo, fit: BoxFit.cover)
                : ExcludeSemantics(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: Spacing.x2,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined, size: 40, color: colors.primary),
                        Text(AppLocalizations.of(context).courseCoverAdd),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
