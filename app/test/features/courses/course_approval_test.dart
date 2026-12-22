import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:procap/core/video_picker.dart';
import 'package:procap/features/courses/courses_repository.dart';
import 'package:procap/features/levels/levels_repository.dart';

import '../../support/fake_courses_repository.dart';
import '../../support/fake_image_picker.dart';
import '../../support/fake_levels_repository.dart';
import '../../support/fake_video_picker.dart';
import '../../support/pump_app.dart';

/// A Platinum member makes a course and sends it; it waits for the ProCap team, and only approved courses show in
/// Explore > Courses. A paid course's lessons stay locked; a free course's lessons play.
void main() {
  const platinum = MyLevel(points: 4000, level: 5, levelMin: 4000, nextMin: 10000, streakDays: 0, longestDays: 0);
  final realPicker = ImagePickerPlatform.instance;

  setUp(() => ImagePickerPlatform.instance = FakeImagePicker(photo: samplePhoto));
  tearDown(() => ImagePickerPlatform.instance = realPicker);

  Future<void> openStudio(WidgetTester tester, FakeCoursesRepository courses, {FakeVideoPicker? videos}) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, levels: FakeLevelsRepository(level: platinum), courses: courses, videos: videos);
    await tester.tap(navButton('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Courses'));
    await tester.pumpAndSettle();
  }

  Future<void> openExploreCourses(WidgetTester tester, FakeCoursesRepository courses) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, courses: courses);
    await openExplore(tester);
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  testWidgets('a Platinum member makes a course; it is sent for approval and shows as waiting', (tester) async {
    final courses = FakeCoursesRepository();
    await openStudio(tester, courses);

    await tester.tap(find.text('Create a course'));
    await tester.pumpAndSettle();
    expect(find.text('Send for approval'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Send for approval')).onPressed, isNull,
        reason: 'nothing to send yet');

    await tester.tap(find.text('Add a cover photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take a photo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Course name'), 'RERA basics');
    await tester.enterText(find.widgetWithText(TextField, 'What people will learn'), 'What RERA asks of an associate.');
    await scrollTo(tester, find.text('Add a lesson'));
    await tester.tap(find.text('Add a lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video from gallery'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.widgetWithText(TextField, 'Lesson 1 name'));
    await tester.enterText(find.widgetWithText(TextField, 'Lesson 1 name'), 'What RERA is');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send for approval'));
    await tester.pumpAndSettle();

    expect(courses.submitted, hasLength(1));
    final sent = courses.submitted.single;
    expect((sent.title, sent.pricePaise, sent.lessons.single.title), ('RERA basics', 0, 'What RERA is'));
    expect(find.textContaining('Sent for approval.'), findsOneWidget);
    await scrollTo(tester, find.text('Waiting for approval by the ProCap team'));
    expect(find.text('RERA basics'), findsOneWidget);
  });

  testWidgets('a lesson may run up to 5 minutes; a longer one is refused with that limit', (tester) async {
    final videos = FakeVideoPicker(error: const VideoTooLongException());
    await openStudio(tester, FakeCoursesRepository(), videos: videos);
    await tester.tap(find.text('Create a course'));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Add a lesson'));
    await tester.tap(find.text('Add a lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video from gallery'));
    await tester.pumpAndSettle();

    expect(videos.maxLengths, [const Duration(minutes: 5)]);
    expect(find.text('This video is longer than 5 minutes. Choose a shorter one.'), findsOneWidget);
  });

  testWidgets("a rejected course shows the team's reason to its maker", (tester) async {
    final courses = FakeCoursesRepository(
      myCourses: [sampleCourse(status: CourseStatus.rejected, reviewNote: 'The second video has no sound.')],
    );
    await openStudio(tester, courses);

    await scrollTo(tester, find.text('Not approved: The second video has no sound.'));
  });

  testWidgets('Explore > Courses lists approved courses and says so when there are none', (tester) async {
    await openExploreCourses(tester, FakeCoursesRepository());
    expect(find.text('No courses yet. Approved courses from Platinum members show here.'), findsOneWidget);
  });

  testWidgets("a paid course's lessons are locked; a free course's lessons play", (tester) async {
    final paid = sampleCourse();
    final free = sampleCourse(id: 'course-2', title: 'Site visit tips', pricePaise: 0, lessonCount: 1);
    final courses = FakeCoursesRepository(
      approvedCourses: [paid, free],
      lessonsById: {
        paid.id: const [CourseLesson(position: 1, title: 'What RERA is', length: Duration(seconds: 50))],
        free.id: const [CourseLesson(position: 1, title: 'Greet the buyer', length: Duration(seconds: 40), videoUrl: 'https://x/lesson-1.mp4')],
      },
    );
    await openExploreCourses(tester, courses);
    expect(find.text('RERA basics'), findsOneWidget);
    expect(find.text('₹99'), findsOneWidget);

    await tester.tap(find.text('RERA basics'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('What RERA is'));
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('Buying courses is coming soon. Until then, only free courses play.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Site visit tips'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Greet the buyer'));
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    await tester.tap(find.text('Greet the buyer'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('video https://x/lesson-1.mp4'), findsOneWidget);
  });
}
