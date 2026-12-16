import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/video_picker.dart';
import 'package:procap/features/tours/add_tour_screen.dart';

import '../../support/fake_tours_repository.dart';
import '../../support/fake_video_picker.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> openNewTour(WidgetTester tester, {required FakeToursRepository tours, FakeVideoPicker? videos}) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, tours: tours, videos: videos);
    await tester.tap(find.byTooltip('Tours'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add tour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Video from gallery'));
    await tester.pumpAndSettle();
  }

  testWidgets('a tour is posted with its place and caption, and the Tours tab says so', (tester) async {
    final tours = FakeToursRepository();
    final videos = FakeVideoPicker();
    await openNewTour(tester, tours: tours, videos: videos);

    expect(find.byType(AddTourScreen), findsOneWidget);
    expect(find.text('30 seconds'), findsOneWidget, reason: 'the video shows how long it is');
    await tester.enterText(find.widgetWithText(TextField, 'Place'), '  Vaishali Nagar ');
    await tester.enterText(find.widgetWithText(TextField, 'About this property'), '3 BHK, park facing');
    await tester.tap(find.text('Post tour'));
    await tester.pumpAndSettle();

    final posted = tours.posted.values.single;
    expect(posted.locality, 'Vaishali Nagar');
    expect(posted.caption, '3 BHK, park facing');
    expect(posted.video, same(sampleVideo));
    expect(find.byType(AddTourScreen), findsNothing);
    expect(find.text('Tour posted'), findsOneWidget);
  });

  testWidgets('a failed upload keeps everything for Try again, which finishes the same tour', (tester) async {
    final tours = FakeToursRepository()..postFailures = 1;
    await openNewTour(tester, tours: tours);

    await tester.tap(find.text('Post tour'));
    await tester.pumpAndSettle();
    expect(find.byType(AddTourScreen), findsOneWidget, reason: 'nothing is lost');
    expect(tours.posted, isEmpty);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(tours.postIds, hasLength(2));
    expect(tours.postIds.toSet(), hasLength(1), reason: 'a retry finishes the same tour, not a second one');
    expect(tours.posted, hasLength(1));
    expect(find.text('Tour posted'), findsOneWidget);
  });

  testWidgets('empty place and caption are left out rather than sent blank', (tester) async {
    final tours = FakeToursRepository();
    await openNewTour(tester, tours: tours);

    await tester.enterText(find.widgetWithText(TextField, 'Place'), '   ');
    await tester.tap(find.text('Post tour'));
    await tester.pumpAndSettle();

    final posted = tours.posted.values.single;
    expect(posted.locality, isNull);
    expect(posted.caption, isNull);
  });

  testWidgets('a video over 60 seconds is refused, and another can be chosen', (tester) async {
    final videos = FakeVideoPicker(error: const VideoTooLongException());
    await openNewTour(tester, tours: FakeToursRepository(), videos: videos);

    expect(find.text('This video is longer than 60 seconds. Choose a shorter one.'), findsOneWidget);
    await tester.tap(find.text('Choose another video'));
    await tester.pumpAndSettle();
    expect(find.text('Post tour'), findsOneWidget);
    expect(videos.asked, hasLength(2));
  });

  testWidgets('cancelling the gallery goes back to Tours without posting', (tester) async {
    final tours = FakeToursRepository();
    await openNewTour(tester, tours: tours, videos: FakeVideoPicker(cancel: true));

    expect(find.byType(AddTourScreen), findsNothing);
    expect(tours.postIds, isEmpty);
  });

  testWidgets('the + menu offers a video tour too', (tester) async {
    usePhoneScreen(tester);
    final tours = FakeToursRepository();
    await pumpProCapApp(tester, tours: tours);
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Video tour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record a video'));
    await tester.pumpAndSettle();
    expect(find.byType(AddTourScreen), findsOneWidget);
  });

  testWidgets('the New tour screen meets the touch-target and label guidelines', (tester) async {
    await openNewTour(tester, tours: FakeToursRepository());
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
