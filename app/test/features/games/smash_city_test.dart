import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/games/daily_progress.dart';
import 'package:procap/features/games/realty_rush/models/level_config.dart' show Difficulty;
import 'package:procap/features/games/smash_city/game/game_controller.dart';
import 'package:procap/features/games/smash_city/game/models.dart';
import 'package:procap/features/games/smash_city/screens/game_screen.dart';
import 'package:procap/features/games/smash_city/screens/home_screen.dart';

import '../../support/silent_audio.dart';

GameController _started(LevelDef l) {
  final g = GameController(l);
  while (g.phase == Phase.countdown) {
    g.update(0.05);
  }
  return g;
}

/// Smash City's own rules and screens.
void main() {
  setUpAll(silenceAudio);

  test('every level, on every kind of day and however high, can be played to the end and speeds up', () {
    for (final l in [for (final d in Difficulty.values) for (final id in [1, 6, 20, 21, 400]) levelFor(id, d)]) {
      final g = _started(l);
      final s0 = g.speed;
      var smashes = 0;
      g.onSmash = (_) => smashes++;
      var over = false;
      g.onGameOver = (_) => over = true;
      for (var i = 0; i < 4000 && g.phase == Phase.playing; i++) {
        g.update(0.05);
        for (var h = 0; h < g.holes.length; h++) {
          if (g.holes[h].kind != ItemKind.bomb) g.tap(h, inside: true);
        }
      }
      expect(over, isTrue, reason: 'level ${l.id} ${l.difficulty.name} ended');
      expect(smashes, greaterThan(0), reason: 'level ${l.id} smashes');
      expect(g.speed, greaterThanOrEqualTo(s0));
    }
  });

  test('smashing a bomb ends the round', () {
    final g = _started(levelFor(3, Difficulty.moderate));
    g.holes[0]
      ..kind = ItemKind.bomb
      ..state = HoleState.up
      ..pop = 1;
    EndReason? reason;
    g.onGameOver = (r) => reason = r;
    g.tap(0, inside: true);
    expect(g.phase, Phase.over);
    expect(reason, EndReason.bomb);
  });

  test('armored building needs two hits, golden is worth 3, clock adds time', () {
    final g = _started(levelFor(5, Difficulty.moderate));
    g.holes[1]
      ..kind = ItemKind.armored
      ..hp = 2
      ..state = HoleState.up
      ..pop = 1;
    g.tap(1, inside: true);
    expect(g.score, 0);
    g.tap(1, inside: true);
    expect(g.score, 1);

    g.holes[2]
      ..kind = ItemKind.golden
      ..hp = 1
      ..state = HoleState.up
      ..pop = 1;
    g.tap(2, inside: true);
    expect(g.score, 4);

    final before = g.totalSeconds;
    g.holes[3]
      ..kind = ItemKind.clock
      ..state = HoleState.up
      ..pop = 1;
    g.tap(3, inside: true);
    expect(g.totalSeconds, before + GameController.clockBonus);
  });

  test('tapping outside the item is a miss', () {
    final g = _started(levelFor(1, Difficulty.easy));
    g.holes[0]
      ..kind = ItemKind.building
      ..state = HoleState.up
      ..pop = 1;
    g.tap(0, inside: false);
    expect(g.score, 0);
    expect(g.streak, 0);
  });

  test('harder days are faster and busier; the twists repeat after level 20, so levels never run out', () {
    final days = [for (final d in Difficulty.values) levelFor(1, d)];
    for (var i = 1; i < days.length; i++) {
      expect(days[i].spawnStart, lessThan(days[i - 1].spawnStart));
      expect(days[i].stayStart, lessThan(days[i - 1].stayStart));
      expect(days[i].sneaky, greaterThanOrEqualTo(days[i - 1].sneaky));
    }
    expect(levelFor(21, Difficulty.easy).name, levelFor(1, Difficulty.easy).name);
    expect(levelFor(1000, Difficulty.moderate).target, greaterThan(0));
  });

  test('no hard days: the week runs easy, moderate, easy, moderate, easy, moderate, moderate from Monday', () {
    final days = [for (var d = 0; d < 7; d++) levelForDay(1, DateTime(2026, 11, 30 + d)).difficulty];
    expect(days, [Difficulty.easy, Difficulty.moderate, Difficulty.easy, Difficulty.moderate, Difficulty.easy, Difficulty.moderate, Difficulty.moderate]);
  });

  test('stars thresholds', () {
    final l = levelFor(1, Difficulty.easy);
    expect(l.starsFor(0), 0);
    expect(l.starsFor(l.target), 3);
  });

  testWidgets("home offers today's level, then says come back tomorrow", (tester) async {
    final progress = DailyProgress.memory('smash_city');
    await tester.pumpWidget(MaterialApp(home: SmashCityHome(progress: progress)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PLAY LEVEL 1'), findsOneWidget);

    progress.completeLevel(2);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('COME BACK TOMORROW'), findsOneWidget);
    expect(find.text('PLAY LEVEL 2'), findsNothing);
  });

  for (final size in const [Size(390, 844), Size(844, 390), Size(1920, 1080)]) {
    testWidgets("home and today's round fit $size", (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final progress = DailyProgress.memory('smash_city');
      await tester.pumpWidget(MaterialApp(home: SmashCityHome(progress: progress)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(MaterialApp(home: GameScreen(progress: progress)));
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tapAt(Offset(size.width / 2, size.height / 2));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  }
}
