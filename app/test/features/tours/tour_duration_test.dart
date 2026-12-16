import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/tours/tours_repository.dart';

void main() {
  test("a tour saves its video's length in milliseconds, so the ranking can tell watched from skipped", () {
    expect(tourDurationMs(const Duration(seconds: 42, milliseconds: 500)), 42500);
    expect(tourDurationMs(const Duration(seconds: 61)), 61000);
  });

  test('a length the phone could not measure is left out rather than sent as zero', () {
    expect(tourDurationMs(Duration.zero), isNull);
    expect(tourDurationMs(const Duration(milliseconds: 999)), isNull);
  });
}
