import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/core/app_update/app_update.dart';

import '../support/fake_app_version_source.dart';
import '../support/pump_app.dart';

void main() {
  Future<void> leaveAndComeBack(WidgetTester tester, FakeAppVersionSource source, Duration away) async {
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    source.clock = source.clock.add(away);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  testWidgets('while in use, a new version shows a bar; Update switches to it', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    expect(find.text('New version ready'), findsNothing, reason: 'the version it opened with is the one running');

    source.live = 'v2';
    await tester.pump(appUpdateCheckEvery);
    await tester.pumpAndSettle();
    expect(find.text('New version ready'), findsOneWidget);
    expect(source.reloads, 0, reason: 'nothing reloads by itself while in use');

    await tester.tap(find.text('Update'));
    expect(source.reloads, 1);
  });

  testWidgets('coming back after a while switches to the new version by itself', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    source.live = 'v2';
    await leaveAndComeBack(tester, source, appUpdateAwayFor);
    expect(source.reloads, 1);
  });

  testWidgets('a quick trip away keeps the screen, so nothing half-typed is lost', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    source.live = 'v2';
    await leaveAndComeBack(tester, source, const Duration(seconds: 20));
    expect(source.reloads, 0);
    expect(find.text('New version ready'), findsOneWidget);
  });

  testWidgets('offline checks change nothing', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    source.live = null;
    await tester.pump(appUpdateCheckEvery);
    await tester.pumpAndSettle();
    expect(find.text('New version ready'), findsNothing);
  });
}
