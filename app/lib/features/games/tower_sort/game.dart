import 'dart:math';
import 'package:flutter/material.dart';

import '../realty_rush/models/level_config.dart' show Difficulty;

/// One level: how many coloured towers to build, floors per tower and spare empty towers. Its size comes from the
/// day's difficulty, which follows the weekly pattern every ProCap game shares; it is never shown to the player.
class LevelConfig {
  const LevelConfig._(this.level, this.difficulty, this.colors, this.capacity, this.empty);

  factory LevelConfig.forLevel(int level, Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => LevelConfig._(level, difficulty, 3, 4, 2),
        Difficulty.moderate => LevelConfig._(level, difficulty, 4, 4, 2),
      };

  /// The level as played on [date].
  factory LevelConfig.forDay(int level, DateTime date) => LevelConfig.forLevel(level, Difficulty.forDate(date));

  /// 1, 2, 3 and so on, without end.
  final int level;
  final Difficulty difficulty;
  final int colors;
  final int capacity;
  final int empty;

  int get towers => colors + empty;

  /// 1-3 stars for a finish time: quick for the level's size earns more.
  int starsFor(int timeMs) {
    final par = colors * capacity * 2500; // about 2.5 seconds a floor
    if (timeMs <= par) return 3;
    if (timeMs <= par * 2) return 2;
    return 1;
  }
}

const floorColors = <Color>[
  Color(0xFFEF5350), // red
  Color(0xFF42A5F5), // blue
  Color(0xFF66BB6A), // green
  Color(0xFFFFCA28), // yellow
  Color(0xFFAB47BC), // purple
  Color(0xFFFF7043), // orange
  Color(0xFF26C6DA), // teal
];

/// A tower is a list of floors, index 0 = ground floor, last = top floor.
/// Each floor is an int (an index into [floorColors]).
typedef Towers = List<List<int>>;

Towers cloneTowers(Towers t) => [for (final x in t) List<int>.of(x)];

bool isTowerDone(List<int> t, int capacity) =>
    t.length == capacity && t.every((f) => f == t.first);

bool isSolved(Towers ts, int capacity) =>
    ts.every((t) => t.isEmpty || isTowerDone(t, capacity));

/// Number of identical floors stacked at the top of a tower.
int topRun(List<int> t) {
  if (t.isEmpty) return 0;
  var n = 1;
  while (n < t.length && t[t.length - 1 - n] == t.last) {
    n++;
  }
  return n;
}

bool canMove(Towers ts, int from, int to, int capacity) {
  if (from == to) return false;
  final a = ts[from];
  final b = ts[to];
  if (a.isEmpty || b.length >= capacity) return false;
  return b.isEmpty || b.last == a.last;
}

/// Moves the top run of floors from [from] to [to]. Returns how many moved.
int moveFloors(Towers ts, int from, int to, int capacity) {
  final a = ts[from];
  final b = ts[to];
  final n = min(topRun(a), capacity - b.length);
  for (var i = 0; i < n; i++) {
    b.add(a.removeLast());
  }
  return n;
}

/// Builds the same shuffled puzzle for a level every time, so everyone who plays it on the same day gets the same
/// challenge.
Towers generateLevel(LevelConfig cfg) {
  final rng = Random(1000 + cfg.level * 77 + cfg.difficulty.index);
  late Towers towers;
  do {
    final pool = <int>[
      for (var c = 0; c < cfg.colors; c++) ...List.filled(cfg.capacity, c),
    ]..shuffle(rng);
    towers = [
      for (var t = 0; t < cfg.colors; t++) pool.sublist(t * cfg.capacity, (t + 1) * cfg.capacity),
      for (var e = 0; e < cfg.empty; e++) <int>[],
    ];
    // Re-shuffle if any tower already starts finished.
  } while (towers.any((t) => isTowerDone(t, cfg.capacity)));
  return towers;
}
