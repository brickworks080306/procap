import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/courses/course_card.dart';

/// A course without a cover photo is drawn in a colour of its own, the same every time it shows.
void main() {
  test('a course keeps its cover colour, and different courses get different colours', () {
    expect(coverTint('course-1'), coverTint('course-1'));
    final tints = {for (final id in ['course-1', 'course-2', 'course-3', 'course-4']) coverTint(id)};
    expect(tints.length, greaterThan(1));
  });
}
