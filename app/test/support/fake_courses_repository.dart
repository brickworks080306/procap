import 'dart:typed_data';

import 'package:procap/features/courses/courses_repository.dart';

/// A course for tests: approved and paid unless told otherwise.
Course sampleCourse({
  String id = 'course-1',
  String title = 'RERA basics',
  int pricePaise = 9900,
  CourseStatus status = CourseStatus.approved,
  String? reviewNote,
  int lessonCount = 2,
}) =>
    Course(
      id: id,
      creatorName: 'Asha Sharma',
      title: title,
      description: 'Everything a new associate needs to know about RERA.',
      pricePaise: pricePaise,
      status: status,
      reviewNote: reviewNote,
      reviewedAt: status == CourseStatus.pending ? null : DateTime(2026, 12, 22, 10),
      createdAt: DateTime(2026, 12, 22, 9),
      lessonCount: lessonCount,
    );

/// What a Create a course form sent.
typedef SubmittedCourse = ({String id, String title, String description, int pricePaise, Uint8List cover, List<NewLesson> lessons});

/// Courses in memory: [approvedCourses] for Explore, [myCourses] for the studio, [lessonsById] per course; [submitted] records
/// what was sent (and adds it to [myCourses] as waiting). Set [error] to make loading or sending fail.
class FakeCoursesRepository implements CoursesRepository {
  FakeCoursesRepository({List<Course>? approvedCourses, List<Course>? myCourses, Map<String, List<CourseLesson>>? lessonsById})
      : approvedCourses = approvedCourses ?? [],
        myCourses = myCourses ?? [],
        lessonsById = lessonsById ?? {};

  final List<Course> approvedCourses;
  final List<Course> myCourses;
  final Map<String, List<CourseLesson>> lessonsById;
  final List<SubmittedCourse> submitted = [];
  Object? error;

  @override
  Future<List<Course>> approved({Course? after}) async {
    if (error case final error?) throw error;
    final start = after == null ? 0 : approvedCourses.indexOf(after) + 1;
    return approvedCourses.skip(start).take(coursesPageSize).toList();
  }

  @override
  Future<List<Course>> mine() async {
    if (error case final error?) throw error;
    return myCourses;
  }

  @override
  Future<Course?> byId(String courseId) async =>
      [...approvedCourses, ...myCourses].where((course) => course.id == courseId).firstOrNull;

  @override
  Future<List<CourseLesson>> lessons(String courseId) async {
    if (error case final error?) throw error;
    return lessonsById[courseId] ?? const [];
  }

  @override
  Future<void> submit({
    required String id,
    required String title,
    required String description,
    required int pricePaise,
    required Uint8List cover,
    required List<NewLesson> lessons,
  }) async {
    if (error case final error?) throw error;
    submitted.add((id: id, title: title, description: description, pricePaise: pricePaise, cover: cover, lessons: lessons));
    myCourses.insert(
      0,
      Course(
        id: id,
        creatorName: 'Me',
        title: title,
        description: description,
        pricePaise: pricePaise,
        status: CourseStatus.pending,
        createdAt: DateTime(2026, 12, 22, 11),
        lessonCount: lessons.length,
      ),
    );
  }
}
