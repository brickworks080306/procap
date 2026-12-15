import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/app_tab.dart';
import 'package:procap/core/event_logger.dart';
import 'package:procap/core/router.dart';

import '../support/fake_event_logger.dart';
import '../support/pump_app.dart';

void main() {
  late List<Map<String, Object?>> taps;

  setUp(() => taps = []);

  Size screenSize(WidgetTester tester) => tester.view.physicalSize / tester.view.devicePixelRatio;

  testWidgets('a tap is recorded with its screen and where it landed, as fractions of the screen', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, taps: recordingEventLogger(taps));
    await openFeed(tester);
    taps.clear();

    final size = screenSize(tester);
    await tester.tapAt(Offset(size.width / 4, size.height / 2));
    await tester.pumpAndSettle();

    expect(taps, [
      {'screen': AppTab.home.path, 'x': 0.25, 'y': 0.5},
    ]);
  });

  testWidgets('a scroll is not a tap and is not recorded', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, taps: recordingEventLogger(taps));
    await openFeed(tester);
    taps.clear();

    final size = screenSize(tester);
    await tester.dragFrom(Offset(size.width / 2, size.height / 2), const Offset(0, -200));
    await tester.pumpAndSettle();

    expect(taps, isEmpty);
  });

  testWidgets('a screen about one person is recorded by its pattern, never with their id', (tester) async {
    usePhoneScreen(tester);
    await pumpProCapApp(tester, taps: recordingEventLogger(taps));
    await openFeed(tester);
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(routerProvider)
        .go('${AppTab.home.path}/people/person-42');
    await tester.pumpAndSettle();
    taps.clear();

    await tester.tapAt(Offset(screenSize(tester).width / 2, 1));
    await tester.pumpAndSettle();

    expect(taps.single['screen'], '${AppTab.home.path}/people/:userId');
    expect(taps.toString(), isNot(contains('person-42')));
  });

  test('nothing is recorded in a session that is not sampled', () {
    final container = ProviderContainer(overrides: [tapsSampledProvider.overrideWithValue(false)]);
    addTearDown(container.dispose);

    expect(container.read(tapLoggerProvider), isNull);
  });
}
