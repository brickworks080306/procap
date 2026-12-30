import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:procap/features/games/realty_rush/models/level_config.dart' show Difficulty;
import 'package:procap/features/games/tower_sort/game.dart';
import 'package:procap/features/games/tower_sort/screens/game_screen.dart';
import 'package:procap/features/games/tower_sort/screens/home_screen.dart';
import 'package:procap/features/games/daily_progress.dart';
import 'package:procap/features/games/tower_sort/widgets/tower_view.dart';

/// Depth-first search for the (from, to) moves that solve [start].
List<(int, int)>? solve(Towers start, int capacity) {
  final seen = <String>{};
  String key(Towers t) => t.map((tower) => tower.join(',')).join('|');

  List<(int, int)>? search(Towers t) {
    if (isSolved(t, capacity)) return [];
    if (!seen.add(key(t))) return null;
    for (var a = 0; a < t.length; a++) {
      for (var b = 0; b < t.length; b++) {
        if (!canMove(t, a, b, capacity)) continue;
        if (t[b].isEmpty && t[a].length == topRun(t[a])) continue;
        final next = cloneTowers(t);
        moveFloors(next, a, b, capacity);
        final rest = search(next);
        if (rest != null) return [(a, b), ...rest];
      }
    }
    return null;
  }

  return search(start);
}

String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// Tower Sort's own rules and screens.
void main() {
  test('no hard days: the week runs easy, moderate, easy, moderate, easy, moderate, moderate from Monday', () {
    final colours = [for (var d = 0; d < 7; d++) LevelConfig.forDay(1, DateTime(2026, 11, 30 + d)).colors];
    expect(colours, [3, 4, 3, 4, 3, 4, 4]);
    expect(LevelConfig.forDay(1, DateTime(2026, 12, 7)).colors, 3, reason: 'the next Monday starts again');
  });

  test('every difficulty makes a puzzle that can be solved, however high the level', () {
    for (final difficulty in Difficulty.values) {
      for (final level in [1, 2, 365, 5000]) {
        final cfg = LevelConfig.forLevel(level, difficulty);
        expect(solve(generateLevel(cfg), cfg.capacity), isNotNull, reason: '$difficulty level $level');
      }
    }
  });

  test('stars come from the finish time, measured against the level size', () {
    final cfg = LevelConfig.forLevel(1, Difficulty.easy); // 12 floors: 30 s for 3 stars, 60 s for 2
    expect(cfg.starsFor(25000), 3);
    expect(cfg.starsFor(45000), 2);
    expect(cfg.starsFor(90000), 1);
  });

  test('one level a day: after solving today, the next waits for tomorrow', () {
    final state = DailyProgress.memory('tower_sort');
    final reported = <int>[];
    state.onLevelSolved = reported.add;

    state.completeLevel(3);
    state.completeLevel(2);

    expect(state.level, 2);
    expect(state.solvedToday, isTrue);
    expect(reported, [3], reason: 'only the first solve of the day counts');
  });

  test('the streak counts days in a row and resets after a missed day', () {
    final now = DateTime.now();
    final state = DailyProgress.memory('tower_sort')..completeLevel(3);
    expect(state.streak, 1);

    state.lastSolvedDay = dayKey(DateTime(now.year, now.month, now.day - 1));
    state.completeLevel(3);
    expect(state.streak, 2, reason: 'yesterday, then today');

    state.lastSolvedDay = dayKey(DateTime(now.year, now.month, now.day - 3));
    expect(state.streak, 0, reason: 'a missed day breaks it');
  });

  testWidgets('home offers today\'s level, then says come back tomorrow; it never ends', (tester) async {
    final state = DailyProgress.memory('tower_sort');
    await tester.pumpWidget(MaterialApp(home: TowerSortHome(state: state)));
    expect(find.text('Play level 1'), findsOneWidget);

    state
      ..level = 999
      ..completeLevel(3);
    await tester.pump();
    expect(find.text('Come back tomorrow'), findsOneWidget);
    expect(find.text('999'), findsOneWidget, reason: 'levels built keeps counting');
  });

  testWidgets('solving the level shows the time, the streak and when the next level opens', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = DailyProgress.memory('tower_sort');
    await tester.pumpWidget(MaterialApp(home: GameScreen(state: state)));

    final cfg = LevelConfig.forDay(1, DateTime.now());
    final towers = find.byType(TowerView);
    for (final (from, to) in solve(generateLevel(cfg), cfg.capacity)!) {
      await tester.tap(towers.at(from));
      await tester.pump();
      await tester.tap(towers.at(to));
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Towers complete!'), findsOneWidget);
    expect(find.text('1-day streak'), findsOneWidget);
    expect(find.text('Come back tomorrow for level 2'), findsOneWidget);
    expect(state.solvedToday, isTrue);
  });

  testWidgets('today\'s level fits on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: GameScreen(state: DailyProgress.memory('tower_sort'))));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(TowerView), findsNWidgets(LevelConfig.forDay(1, DateTime.now()).towers));
  });
}
