import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/widgets/procap_intro.dart';
import 'package:procap/core/widgets/procap_wordmark.dart';
import 'package:procap/l10n/app_localizations.dart';

import '../support/fake_auth_service.dart';
import '../support/pump_app.dart';

// The opening intro covers the first screen, flies the name onto the screen's own wordmark, then gets out of the way.
Future<void> _pumpIntro(WidgetTester tester) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => ProcapIntro(child: child!),
      home: const Scaffold(
        body: SafeArea(child: Align(alignment: Alignment.topLeft, child: SizedBox(width: 160, child: ProcapWordmark()))),
      ),
    ),
  );
}

double _wordmarkOpacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.descendant(of: find.byType(ProcapWordmark), matching: find.byType(Opacity))).opacity;

Finder get _screenName => find.descendant(of: find.byType(ProcapWordmark), matching: find.text('PROCAP'));
Finder get _flyingName => find.descendant(of: find.byType(Positioned), matching: find.text('PROCAP')).last;

void main() {
  testWidgets('the screen\'s own name stays hidden until the flying name lands on it, then the intro is gone', (tester) async {
    await _pumpIntro(tester);
    expect(find.text('PROCAP'), findsNWidgets(2));
    expect(_wordmarkOpacity(tester), 0);

    await tester.pump(ProcapIntro.duration - const Duration(milliseconds: 20));
    final landing = tester.getRect(_flyingName);
    final target = tester.getRect(_screenName);
    expect((landing.center - target.center).distance, lessThan(2), reason: 'the name lands where the screen shows it');
    expect((landing.height - target.height).abs(), lessThan(1));

    await tester.pumpAndSettle();
    expect(find.text('PROCAP'), findsOneWidget);
    expect(_wordmarkOpacity(tester), 1);
  });

  for (final signedIn in [true, false]) {
    testWidgets(signedIn ? 'signed in, the name settles in the top bar\'s corner' : 'signed out, the name rises to the top of the login page', (tester) async {
      await pumpProCapApp(tester, intro: true, auth: FakeAuthService(isSignedIn: signedIn));
      final steps = ProcapIntro.duration.inMilliseconds ~/ 100 - 1;
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 80));
      final landing = tester.getRect(_flyingName);
      final target = tester.getRect(_screenName);
      expect((landing.center - target.center).distance, lessThan(2));
      expect(target.top, lessThan(120), reason: 'the name ends at the top of the screen');
      if (signedIn) expect(target.left, lessThan(40), reason: 'in the corner');
      await tester.pumpAndSettle();
      expect(_wordmarkOpacity(tester), 1);
    });
  }

  test('the parts go at least one full round around the name before they merge into it', () {
    expect(ProcapIntro.orbitTurnsAt(ProcapIntro.mergeStart), greaterThanOrEqualTo(1));
  });

  testWidgets('a tap skips the circling and goes straight to the name flying into place', (tester) async {
    await _pumpIntro(tester);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(180, 390));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.text('PROCAP'), findsOneWidget, reason: 'done well before the full intro');
  });

  testWidgets('phones set to reduce motion never see the intro', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpIntro(tester);
    expect(find.text('PROCAP'), findsOneWidget);
    expect(_wordmarkOpacity(tester), 1);
  });
}
