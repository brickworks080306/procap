import 'package:flutter/material.dart';

import '../../realty_rush/models/level_config.dart' show Difficulty;

enum BuildingType { house, apartment, skyscraper, office, tower, shop }

class BuildingStyle {
  final Color body;
  final Color accent;
  final Color roof;
  const BuildingStyle(this.body, this.accent, this.roof);
}

/// Soft pastel palette per building.
const buildingStyles = <BuildingType, BuildingStyle>{
  BuildingType.house: BuildingStyle(Color(0xFFFFE2BC), Color(0xFFFFF3C9), Color(0xFFF2766E)),
  BuildingType.apartment: BuildingStyle(Color(0xFFFFB9CB), Color(0xFFFFF3C9), Color(0xFFB98BD9)),
  BuildingType.skyscraper: BuildingStyle(Color(0xFF9DD3F6), Color(0xFFE9F6FF), Color(0xFF6FA9E3)),
  BuildingType.office: BuildingStyle(Color(0xFFCBBBF6), Color(0xFFFFF3C9), Color(0xFF9D8BE3)),
  BuildingType.tower: BuildingStyle(Color(0xFFA8E6C6), Color(0xFFF1FFF7), Color(0xFF6CC79C)),
  BuildingType.shop: BuildingStyle(Color(0xFFFFE08C), Color(0xFFFFFFFF), Color(0xFFFF9F6B)),
};

const goldenStyle = BuildingStyle(Color(0xFFFFD75E), Color(0xFFFFFBE0), Color(0xFFFFB13B));

/// What is sitting in a hole.
enum ItemKind { building, golden, armored, bomb, clock }

/// One playable level with its own twist. Its speed and pressure come from the day's difficulty, which follows the
/// weekly pattern every ProCap game shares and is never shown to the player.
class LevelDef {
  /// 1, 2, 3 and so on, without end.
  final int id;
  final Difficulty difficulty;
  final String name;
  final String twist;
  final int seconds;

  /// Score for 3 stars. 2 stars = 70%, 1 star = 40%.
  final int target;
  final double riseStart;
  final double stayStart;
  final double spawnStart;
  final int maxStart;
  final int maxEnd;

  /// Extra speed gained over the round (0.5 = 50% faster at the end).
  final double ramp;
  final double bomb;
  final double golden;
  final double armored;
  final double clock;

  /// Minimum timings so late levels stay humanly possible.
  final double riseFloor;
  final double stayFloor;
  final double spawnFloor;

  /// Chance that a spawn brings a second item along.
  final double twin;
  final IconData icon;
  final List<Color> colors;

  const LevelDef({
    required this.id,
    required this.difficulty,
    required this.name,
    required this.twist,
    required this.seconds,
    required this.target,
    required this.riseStart,
    required this.stayStart,
    required this.spawnStart,
    required this.maxStart,
    required this.maxEnd,
    required this.ramp,
    required this.icon,
    required this.colors,
    this.bomb = 0,
    this.golden = 0,
    this.armored = 0,
    this.clock = 0,
    this.twin = 0,
    this.riseFloor = 0.18,
    this.stayFloor = 0.6,
    this.spawnFloor = 0.5,
  });

  /// Share of bombs that arrive disguised as buildings.
  double get sneaky => const [0.0, 0.12][difficulty.index];

  /// Red warning glow under bombs: on easy days only.
  bool get bombGlow => difficulty == Difficulty.easy;

  /// Most extra seconds clocks can add in one round.
  double get maxBonus => seconds * 0.6;

  int starsFor(int score) {
    if (score >= target) return 3;
    if (score >= target * 0.7) return 2;
    if (score >= target * 0.4) return 1;
    return 0;
  }
}

class _Spec {
  final String name;
  final String twist;
  final int seconds;
  final IconData icon;
  final List<Color> colors;
  final double bomb, golden, armored, clock, twin;
  const _Spec(this.name, this.twist, this.seconds, this.icon, this.colors, {this.bomb = 0, this.golden = 0, this.armored = 0, this.clock = 0, this.twin = 0});
}

const _pastel = [
  [Color(0xFFFFE08A), Color(0xFFFFB86B)],
  [Color(0xFF9DD3F6), Color(0xFF6FA9E3)],
  [Color(0xFFFFA39B), Color(0xFFEF6A6A)],
  [Color(0xFFA8E6C6), Color(0xFF5FC59A)],
  [Color(0xFFCBBBF6), Color(0xFF9D8BE3)],
  [Color(0xFFFFB3C7), Color(0xFFE98BB0)],
  [Color(0xFFC3CEE6), Color(0xFF8E9DC4)],
  [Color(0xFFFFD75E), Color(0xFFFF9F43)],
];

List<Color> _c(int i) => _pastel[i % _pastel.length];

/// The twists, used in turn: level 21 starts the list again. Speed and pressure are NOT listed here: they come
/// from the day's difficulty.
final _specs = <_Spec>[
  _Spec('Sunny Start', 'Easy does it. Watch out for the odd bomb!', 40, Icons.wb_sunny_rounded, _c(0), bomb: 0.12),
  _Spec('Main Street', 'More buildings, more bombs.', 45, Icons.location_city_rounded, _c(1), bomb: 0.14),
  _Spec('Bomb Squad', 'Lots of bombs in the crowd. Smash one and it is over!', 45, Icons.warning_amber_rounded, _c(2), bomb: 0.22),
  _Spec('Golden Hour', 'Golden buildings are worth 3!', 45, Icons.auto_awesome_rounded, _c(7), golden: 0.14, bomb: 0.10),
  _Spec('Steel Town', 'Armored towers take two hits.', 50, Icons.shield_rounded, _c(6), armored: 0.24, bomb: 0.12),
  _Spec('Overtime', 'Short on time. Smash clocks for +4 seconds.', 30, Icons.timer_rounded, _c(3), clock: 0.14, bomb: 0.14),
  _Spec('Double Trouble', 'Buildings pop up in pairs.', 50, Icons.filter_2_rounded, _c(4), twin: 0.4, bomb: 0.14, golden: 0.06),
  _Spec('Gold Rush', 'Lots of gold. Do not hesitate!', 40, Icons.monetization_on_rounded, _c(7), golden: 0.3, bomb: 0.14),
  _Spec('Bomb Storm', 'Bombs everywhere. Aim carefully!', 50, Icons.local_fire_department_rounded, _c(2), bomb: 0.30, armored: 0.1, clock: 0.06),
  _Spec('Rush Hour', 'A bit of everything.', 55, Icons.rocket_launch_rounded, _c(5), bomb: 0.16, golden: 0.1, armored: 0.12, clock: 0.06, twin: 0.3),
  _Spec('Skyline', 'Armored buildings arrive in pairs.', 50, Icons.apartment_rounded, _c(1), twin: 0.35, armored: 0.2, bomb: 0.16),
  _Spec('Clock Tower', 'Clocks and gold, but plenty of bombs.', 35, Icons.alarm_rounded, _c(3), clock: 0.12, golden: 0.12, bomb: 0.18),
  _Spec('Iron Fist', 'Almost everything is armored.', 55, Icons.hardware_rounded, _c(6), armored: 0.42, bomb: 0.18),
  _Spec('Treasure Hunt', 'Gold everywhere, if you are quick enough.', 45, Icons.diamond_rounded, _c(7), golden: 0.35, armored: 0.1, bomb: 0.2),
  _Spec('Minefield', 'Bombs, bombs and more bombs.', 50, Icons.dangerous_rounded, _c(2), bomb: 0.38, clock: 0.08, golden: 0.08),
  _Spec('Twin Towers', 'Pairs of tough towers.', 55, Icons.layers_rounded, _c(4), twin: 0.6, armored: 0.22, bomb: 0.2),
  _Spec('Speed Demon', 'Short, sharp and very fast.', 45, Icons.speed_rounded, _c(0), twin: 0.3, golden: 0.12, bomb: 0.2, clock: 0.06),
  _Spec('Midnight Rush', 'Armor, gold, pairs and bombs.', 60, Icons.nightlight_round, _c(4), bomb: 0.3, armored: 0.2, golden: 0.12, twin: 0.35, clock: 0.08),
  _Spec('Chaos City', 'Nothing is safe. Stay sharp!', 65, Icons.bolt_rounded, _c(5), bomb: 0.32, armored: 0.22, golden: 0.14, twin: 0.45, clock: 0.08),
  _Spec('Demolition Day', 'Everything at once. Good luck!', 75, Icons.emoji_events_rounded, _c(5), bomb: 0.34, armored: 0.24, golden: 0.16, twin: 0.5, clock: 0.1),
];

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// The level as played on [date].
LevelDef levelForDay(int level, DateTime date) => levelFor(level, Difficulty.forDate(date));

LevelDef levelFor(int id, Difficulty difficulty) {
  final sp = _specs[(id - 1) % _specs.length];
  final d = const [0.1, 0.4][difficulty.index]; // 0 = gentle, 1 = hardest
  final rise = _lerp(0.38, 0.19, d);
  final stay = _lerp(1.75, 0.85, d);
  final spawn = _lerp(1.15, 0.52, d);
  final ramp = _lerp(0.4, 0.95, d);
  final riseFloor = _lerp(0.18, 0.14, d);
  final stayFloor = _lerp(0.62, 0.5, d);
  final spawnFloor = _lerp(0.5, 0.36, d);
  final maxStart = 2 + (d > 0.35 ? 1 : 0) + (d > 0.7 ? 1 : 0);
  final maxEnd = 3 + (d * 4).round();

  // Rough items per second -> a target that grows with the level.
  final avgSpawn = (spawn * 1.05 / (1 + ramp * 0.5)).clamp(spawnFloor, 5.0);
  final perItem = 1 + sp.twin + sp.golden * 2 - sp.bomb;
  final target = (sp.seconds / avgSpawn * 0.5 * perItem).round().clamp(10, 200);

  return LevelDef(
    id: id,
    difficulty: difficulty,
    name: sp.name,
    twist: sp.twist,
    seconds: sp.seconds,
    target: target,
    riseStart: rise,
    stayStart: stay,
    spawnStart: spawn,
    maxStart: maxStart,
    maxEnd: maxEnd,
    ramp: ramp,
    bomb: sp.bomb,
    golden: sp.golden,
    armored: sp.armored,
    clock: sp.clock,
    twin: sp.twin,
    riseFloor: riseFloor,
    stayFloor: stayFloor,
    spawnFloor: spawnFloor,
    icon: sp.icon,
    colors: sp.colors,
  );
}


enum HoleState { empty, rising, up, hiding, smashed }

class Hole {
  HoleState state = HoleState.empty;
  ItemKind kind = ItemKind.building;
  BuildingType type = BuildingType.house;

  /// 0 = fully hidden, 1 = fully out.
  double pop = 0;

  /// Seconds elapsed in the current state.
  double t = 0;

  /// Seconds since this item appeared (for animation).
  double age = 0;

  double riseDur = 0.25;
  double stayDur = 1.0;
  double hideDur = 0.25;

  /// Hits left before a building breaks (armored = 2).
  int hp = 1;

  /// Bomb dressed up as a building until [revealAt] (seconds since it appeared).
  bool disguised = false;
  bool revealed = false;
  double revealAt = 0;

  /// Red warning glow under bombs (early levels only).
  bool glow = true;

  bool get showsBomb => kind == ItemKind.bomb && (!disguised || age >= revealAt);

  /// Short shake after a non-lethal hit (armored).
  double hitShake = 0;

  int crackSeed = 0;
  double tilt = 0;
  double smashT = 0;

  bool get active => state != HoleState.empty;
}
