import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/tours/tours_repository.dart';
import 'package:procap/features/tours/tours_screen.dart';

import '../../support/fake_event_logger.dart';
import '../../support/fake_tours_repository.dart';
import '../../support/pump_app.dart';

void main() {
  Future<void> openTours(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Tours'));
    await tester.pumpAndSettle();
  }

  Future<void> swipeUp(WidgetTester tester) async {
    await tester.fling(find.byType(PageView), const Offset(0, -400), 1000);
    await tester.pumpAndSettle();
  }

  testWidgets('Tours shows the newest tour first: its video, author, place and caption', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      tours: FakeToursRepository(
        tours: [
          sampleTour(
            't1',
            author: 'Meera Iyer',
            locality: 'Vaishali Nagar',
            caption: '3 BHK walkthrough, ready to move',
          ),
          sampleTour('t2', author: 'Kabir Rao', minutesAgo: 60),
        ],
      ),
    );
    await openTours(tester);

    expect(find.bySemanticsLabel('video https://videos.test/t1.mp4'), findsOneWidget);
    expect(find.text('Meera Iyer'), findsOneWidget);
    expect(find.text('Vaishali Nagar'), findsOneWidget);
    expect(find.text('3 BHK walkthrough, ready to move'), findsOneWidget);
    expect(find.text('Kabir Rao'), findsNothing, reason: 'one tour per screen, like a reel');
  });

  testWidgets('a tour shows its cover under the video, so it is never black while the video loads', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      tours: FakeToursRepository(tours: [sampleTour('t1', posterUrl: 'https://videos.test/t1.jpg')]),
    );
    await openTours(tester);

    final cover = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is NetworkImage &&
          (widget.image as NetworkImage).url == 'https://videos.test/t1.jpg',
    );
    expect(cover, findsOneWidget);
    final video = find.bySemanticsLabel('video https://videos.test/t1.mp4');
    final stack = find.ancestor(of: video, matching: find.byType(Stack)).first;
    final layers = tester.widget<Stack>(stack).children;
    expect(
      layers.indexWhere((layer) => layer is Image),
      lessThan(layers.indexWhere((layer) => layer is! Image)),
      reason: 'the cover is drawn first, so the video covers it once it plays',
    );
  });

  testWidgets('while tours load, the shape of a tour shows instead of a black screen', (tester) async {
    usePhoneScreen(tester);
    final tours = FakeToursRepository(tours: [sampleTour('t1')])..hold = Completer<void>();
    await pumpProCapApp(tester, tours: tours);
    await tester.tap(find.byTooltip('Tours'));
    await tester.pump();

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    tours.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    expect(find.text('Meera Iyer'), findsOneWidget);
  });

  testWidgets('swiping up shows the next tour, and the next page loads before the last one', (tester) async {
    usePhoneScreen(tester);
    final tours = FakeToursRepository(
      tours: [for (var i = 1; i <= 7; i++) sampleTour('t$i', author: 'Associate $i', minutesAgo: i * 10)],
    );
    await pumpProCapApp(tester, tours: tours);
    await openTours(tester);
    expect(tours.pagesAsked, [null], reason: 'only the first page at first');

    await swipeUp(tester);
    expect(find.text('Associate 2'), findsOneWidget);
    expect(find.text('Associate 1'), findsNothing);

    await swipeUp(tester);
    await swipeUp(tester);
    expect(find.text('Associate 4'), findsOneWidget);
    expect(tours.pagesAsked, [null, 't5'], reason: 'two tours from the end of the first page, the next page loads');

    for (var i = 0; i < 3; i++) {
      await swipeUp(tester);
    }
    expect(find.text('Associate 7'), findsOneWidget, reason: 'the second page follows on without a gap');
  });

  testWidgets('a tour watched for a while is logged as viewed, one swiped past quickly as skipped', (tester) async {
    usePhoneScreen(tester);
    final sent = <Map<String, Object?>>[];
    await pumpProCapApp(
      tester,
      events: recordingEventLogger(sent),
      tours: FakeToursRepository(tours: [sampleTour('t1'), sampleTour('t2'), sampleTour('t3')]),
    );
    await openTours(tester);

    await tester.pump(tourViewDwell + const Duration(milliseconds: 100));
    await swipeUp(tester);
    await swipeUp(tester);

    List<Object?> eventsFor(String id) => [
      for (final row in sent)
        if (row['subject_id'] == id) row['name'],
    ];
    expect(eventsFor('t1'), ['view']);
    expect(eventsFor('t2'), ['skip']);
    expect(sent.firstWhere((row) => row['subject_id'] == 't1'), containsPair('subject_type', 'tour'));
  });

  test('a tour that a later page brings again is shown once', () async {
    final first = [for (var i = 1; i <= toursPageSize; i++) sampleTour('t$i')];
    final container = ProviderContainer(
      overrides: [
        toursRepositoryProvider.overrideWithValue(
          FakeToursRepository(
            pages: [
              first,
              [first.last, sampleTour('t6')],
            ],
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(toursProvider, (_, _) {});

    await container.read(toursProvider.future);
    await container.read(toursProvider.notifier).loadMore();

    expect(
      [for (final tour in container.read(toursProvider).value!.items) tour.id],
      ['t1', 't2', 't3', 't4', 't5', 't6'],
    );
  });

  testWidgets('tours that cannot load say so, and Try again loads them', (tester) async {
    usePhoneScreen(tester);
    final tours = FakeToursRepository(tours: [sampleTour('t1', author: 'Meera Iyer')])..failing = true;
    await pumpProCapApp(tester, tours: tours);
    await openTours(tester);
    expect(find.text('Meera Iyer'), findsNothing);

    tours.failing = false;
    await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Meera Iyer'), findsOneWidget);
  });

  testWidgets('a tour without a place or caption shows just its author', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(
      tester,
      tours: FakeToursRepository(tours: [sampleTour('t1', author: 'Meera Iyer', locality: null)]),
    );
    await openTours(tester);

    expect(find.text('Meera Iyer'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('a tour meets touch-target, label and contrast guidelines in ${brightness.name} mode', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pumpProCapApp(
        tester,
        tours: FakeToursRepository(tours: [sampleTour('t1', caption: 'Corner villa with a lawn')]),
      );
      await openTours(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  }
}
