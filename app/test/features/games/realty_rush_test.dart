import 'package:flutter/material.dart';
import 'package:procap/features/games/realty_rush/models/level_config.dart';
import 'package:procap/features/games/realty_rush/realty_rush.dart';
import 'package:procap/features/games/realty_rush/state/game_state.dart';
import 'package:procap/features/games/realty_rush/state/puzzle_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/silent_audio.dart';

/// Realty Rush's own rules and screens, run inside ProCap's wrapper.
void main() {
  setUpAll(silenceAudio);

  test('locked pieces cannot be moved', () {
    final c = PuzzleController(LevelConfig.forLevel(3, Difficulty.easy))..start();
    final locked = List.generate(c.slots.length, (i) => i).where(c.isCorrect).toList();
    // force one piece home
    if (locked.isEmpty) {
      final from = c.slots.indexOf(0);
      c.swap(from, 0);
    }
    final lockedSlot = List.generate(c.slots.length, (i) => i).firstWhere(c.isCorrect);
    final other = List.generate(c.slots.length, (i) => i).firstWhere((i) => !c.isCorrect(i));
    final before = List<int>.from(c.slots);
    c.swap(lockedSlot, other);
    c.tap(lockedSlot);
    expect(c.slots, before);
    expect(c.selected, isNull);
    c.dispose();
  });

  test('no hard days: the week runs easy, moderate, easy, moderate, easy, moderate, moderate from Monday', () {
    // 2026-11-30 is a Monday.
    final days = [for (var d = 0; d < 7; d++) Difficulty.forDate(DateTime(2026, 11, 30 + d))];
    expect(days, [
      Difficulty.easy,
      Difficulty.moderate,
      Difficulty.easy,
      Difficulty.moderate,
      Difficulty.easy,
      Difficulty.moderate,
      Difficulty.moderate,
    ]);
    expect(Difficulty.forDate(DateTime(2026, 12, 7)), Difficulty.easy, reason: 'the next Monday starts again');
    final easy = LevelConfig.forLevel(5, Difficulty.easy);
    final moderate = LevelConfig.forLevel(5, Difficulty.moderate);
    expect(easy.cells, lessThan(moderate.cells));
    expect(moderate.seconds / moderate.cells, lessThan(easy.seconds / easy.cells));
  });

  test('one level a day: after solving today, the next waits for tomorrow', () {
    final g = GameState.memory();
    expect(g.solvedToday, isFalse);
    g.completeLevel(1, 3);
    expect(g.solvedToday, isTrue);
    expect(g.unlocked, 2);
    g.completeLevel(2, 3);
    expect(g.unlocked, 2, reason: 'a second level the same day does not count');
    expect(g.starsFor(2), 0);
  });

  test('the streak counts days in a row and resets after a missed day', () {
    final now = DateTime.now();
    String day(int back) {
      final d = DateTime(now.year, now.month, now.day - back);
      return '${d.year}-${d.month}-${d.day}';
    }

    final g = GameState.memory();
    g.completeLevel(1, 2);
    expect(g.streak, 1);

    // The next day: yesterday's streak still shows, and solving today adds one.
    g.lastSolvedDay = day(1);
    expect(g.solvedToday, isFalse);
    expect(g.streak, 1);
    g.completeLevel(2, 3);
    expect(g.streak, 2);

    final missed = GameState.memory()..lastSolvedDay = day(2);
    expect(missed.streak, 0, reason: 'a missed day resets the streak');
  });

  test('stars come from time remaining', () {
    expect(LevelConfig.starsFor(60, 100), 3);
    expect(LevelConfig.starsFor(30, 100), 2);
    expect(LevelConfig.starsFor(5, 100), 1);
  });

  test('puzzle never starts solved; swapping to identity wins', () {
    final c = PuzzleController(LevelConfig.forLevel(3, Difficulty.easy));
    expect(c.isSolved, isFalse);
    c.start();
    for (var i = 0; i < c.slots.length; i++) {
      if (c.slots[i] != i) c.swap(c.slots.indexOf(i), i);
    }
    expect(c.status, GameStatus.won);
    c.dispose();
  });

  test('time up -> addTime resumes play', () {
    final c = PuzzleController(LevelConfig.forLevel(1, Difficulty.easy));
    c.start();
    c.timeLeft.value = 0.05;
    c.status = GameStatus.timeUp;
    c.addTime(20);
    expect(c.status, GameStatus.playing);
    expect(c.timeLeft.value, closeTo(20.05, 0.001));
    c.dispose();
  });

  test('spending coins and level unlock', () {
    final g = GameState.memory();
    final start = g.coins;
    expect(g.spend(start + 1), isFalse);
    expect(g.spend(40), isTrue);
    expect(g.coins, start - 40);
    g.completeLevel(1, 3);
    expect(g.unlocked, 2);
    expect(g.starsFor(1), 3);
  });

  testWidgets("after today's level, home says come back tomorrow instead of Play", (tester) async {
    final g = GameState.memory();
    g.completeLevel(1, 3);
    await tester.pumpWidget(MaterialApp(home: RealtyRushGame(state: g)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Come back tomorrow'), findsOneWidget);
    expect(find.textContaining('Play level'), findsNothing);
    expect(find.text('Tomorrow'), findsOneWidget);
  });

  testWidgets('home screen shows the play button', (tester) async {
    final g = GameState.memory();
    await tester.pumpWidget(MaterialApp(home: RealtyRushGame(state: g)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Play level 1'), findsOneWidget);
    expect(find.text('Realty Rush'), findsOneWidget);
  });
}
