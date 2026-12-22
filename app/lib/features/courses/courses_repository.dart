import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/paged_list.dart';
import '../../core/photo_picker.dart';
import '../../core/time_cursor.dart';
import '../../core/upload_once.dart';
import '../../core/video_picker.dart';

const coursesPageSize = 20;

/// Files stay in the private course-files bucket; links last an hour, long enough to watch a lesson.
const _linkSeconds = 3600;
const _bucket = 'course-files';
const _columns =
    'id, creator_id, title, description, price_paise, status, review_note, reviewed_at, created_at, '
    'creator:profiles(full_name), course_lessons(count)';

enum CourseStatus { pending, approved, rejected }

/// A course as a list shows it. [coverUrl] is null when the cover cannot be opened.
class Course {
  const Course({
    required this.id,
    required this.creatorName,
    required this.title,
    required this.description,
    required this.pricePaise,
    required this.status,
    this.reviewNote,
    this.reviewedAt,
    required this.createdAt,
    required this.lessonCount,
    this.coverUrl,
  });

  final String id;
  final String creatorName;
  final String title;
  final String description;
  final int pricePaise;
  final CourseStatus status;
  final String? reviewNote;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final int lessonCount;
  final String? coverUrl;

  bool get isFree => pricePaise == 0;
}

/// One lesson. [videoUrl] is null when the reader may not play it yet (a paid course before buying).
class CourseLesson {
  const CourseLesson({required this.position, required this.title, required this.length, this.videoUrl});

  final int position;
  final String title;
  final Duration length;
  final String? videoUrl;
}

/// A lesson on the Create a course form, before it is sent.
class NewLesson {
  const NewLesson({required this.title, required this.video});

  final String title;
  final PickedVideo video;
}

final coursesRepositoryProvider = Provider<CoursesRepository>((ref) => CoursesRepository(Supabase.instance.client));

/// Approved courses for Explore > Courses, newest approval first.
final approvedCoursesProvider = AsyncNotifierProvider.autoDispose<ApprovedCoursesController, PagedList<Course>>(
  ApprovedCoursesController.new,
);

class ApprovedCoursesController extends PagedListController<Course> {
  @override
  int get pageSize => coursesPageSize;

  @override
  Future<List<Course>> fetchPage(Course? after) => ref.read(coursesRepositoryProvider).approved(after: after);
}

/// The signed-in person's own courses, whatever their review says.
final myCoursesProvider = FutureProvider.autoDispose<List<Course>>((ref) => ref.watch(coursesRepositoryProvider).mine());

/// One course by its id.
final courseProvider = FutureProvider.autoDispose.family<Course?, String>((ref, courseId) => ref.watch(coursesRepositoryProvider).byId(courseId));

/// One course's lessons.
final courseLessonsProvider = FutureProvider.autoDispose.family<List<CourseLesson>, String>(
  (ref, courseId) => ref.watch(coursesRepositoryProvider).lessons(courseId),
);

class CoursesRepository {
  CoursesRepository(this._client);

  final SupabaseClient _client;

  Future<List<Course>> approved({Course? after}) async {
    final rows = await _client
        .from('courses')
        .select(_columns)
        .eq('status', 'approved')
        .pageByTime(afterTime: after?.reviewedAt, afterId: after?.id, limit: coursesPageSize, timeColumn: 'reviewed_at');
    return _withCovers(rows);
  }

  // ponytail: a creator makes at most 3 a day; page this when someone has more than 50.
  Future<List<Course>> mine() async {
    final rows = await _client
        .from('courses')
        .select(_columns)
        .eq('creator_id', _client.auth.currentUser!.id)
        .order('created_at', ascending: false)
        .limit(50);
    return _withCovers(rows);
  }

  Future<List<CourseLesson>> lessons(String courseId) async {
    final course = await _client.from('courses').select('creator_id').eq('id', courseId).single();
    final rows = await _client
        .from('course_lessons')
        .select('position, title, duration_ms')
        .eq('course_id', courseId)
        .order('position');
    final folder = '${course['creator_id']}/$courseId';
    // Storage refuses links to lessons the reader may not play; those stay locked.
    final links = await _client.storage
        .from(_bucket)
        .createSignedUrlsResult([for (final row in rows) '$folder/lesson-${row['position']}.mp4'], _linkSeconds);
    final urlByPath = {for (final link in links.whereType<SignedUrlSuccess>()) link.path: link.signedUrl};
    return [
      for (final row in rows)
        CourseLesson(
          position: row['position'] as int,
          title: row['title'] as String,
          length: Duration(milliseconds: row['duration_ms'] as int),
          videoUrl: urlByPath['$folder/lesson-${row['position']}.mp4'],
        ),
    ];
  }

  /// Uploads the cover and every lesson video into the person's folder, then sends the course for approval. Safe to
  /// call again with the same [id] after a failure: what already went up is kept.
  Future<void> submit({
    required String id,
    required String title,
    required String description,
    required int pricePaise,
    required Uint8List cover,
    required List<NewLesson> lessons,
  }) async {
    final bucket = _client.storage.from(_bucket);
    final folder = '${_client.auth.currentUser!.id}/$id';
    await uploadOnce(bucket, '$folder/cover.jpg', cover, photoContentType(cover) ?? 'image/jpeg');
    for (final (index, lesson) in lessons.indexed) {
      await uploadOnce(bucket, '$folder/lesson-${index + 1}.mp4', lesson.video.bytes, 'video/mp4');
    }
    await _client.rpc<void>('submit_course', params: {
      'course': id,
      'title': title,
      'description': description,
      'price_paise': pricePaise,
      'lessons': [
        for (final lesson in lessons) {'title': lesson.title, 'duration_ms': lesson.video.length.inMilliseconds.clamp(1000, 301000)},
      ],
    });
  }

  /// One course, for a link opened without its list (a notification). Null when it is not there or not shown.
  Future<Course?> byId(String courseId) async {
    final rows = await _client.from('courses').select(_columns).eq('id', courseId).limit(1);
    return (await _withCovers(rows)).firstOrNull;
  }

  Future<List<Course>> _withCovers(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return const [];
    String coverPath(Map<String, dynamic> row) => '${row['creator_id']}/${row['id']}/cover.jpg';
    final links = await _client.storage.from(_bucket).createSignedUrlsResult([for (final row in rows) coverPath(row)], _linkSeconds);
    final urlByPath = {for (final link in links.whereType<SignedUrlSuccess>()) link.path: link.signedUrl};
    return [
      for (final row in rows)
        Course(
          id: row['id'] as String,
          creatorName: (row['creator'] as Map<String, dynamic>?)?['full_name'] as String? ?? '',
          title: row['title'] as String,
          description: row['description'] as String,
          pricePaise: row['price_paise'] as int,
          status: CourseStatus.values.byName(row['status'] as String),
          reviewNote: row['review_note'] as String?,
          reviewedAt: switch (row['reviewed_at']) { final String at => DateTime.parse(at), _ => null },
          createdAt: DateTime.parse(row['created_at'] as String),
          lessonCount: ((row['course_lessons'] as List<dynamic>?)?.firstOrNull as Map<String, dynamic>?)?['count'] as int? ?? 0,
          coverUrl: urlByPath[coverPath(row)],
        ),
    ];
  }
}
