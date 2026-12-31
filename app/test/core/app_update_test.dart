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

  testWidgets('while in use, a new version changes nothing on screen and never reloads by itself', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    source.live = 'v2';
    await tester.pump(const Duration(minutes: 30));
    await tester.pumpAndSettle();
    expect(source.reloads, 0);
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
  });

  testWidgets('offline on coming back changes nothing', (tester) async {
    final source = FakeAppVersionSource();
    await pumpProCapApp(tester, appVersion: source);
    source.live = null;
    await leaveAndComeBack(tester, source, appUpdateAwayFor);
    expect(source.reloads, 0);
  });
}
