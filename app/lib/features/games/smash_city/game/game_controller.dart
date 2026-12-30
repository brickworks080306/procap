import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';

enum Phase { countdown, playing, paused, over }

enum EndReason { timeUp, bomb }

class SmashEvent {
  final int index;
  final BuildingType type;
  final ItemKind kind;
  final int streak;
  final int points;
  const SmashEvent(this.index, this.type, this.kind, this.streak, this.points);
}

/// Pure game logic. The screen drives [update] from a Ticker.
class GameController extends ChangeNotifier {
  GameController(this.level) {
    holes = List.generate(holeCount, (_) => Hole());
    totalSeconds = level.seconds.toDouble();
  }

  static const holeCount = 12;
  static const speedSteps = 5;
  static const countdownSeconds = 3.0;
  static const clockBonus = 4.0;

  final LevelDef level;
  final _rnd = math.Random();
  late final List<Hole> holes;
  late double totalSeconds;

  Phase phase = Phase.countdown;
  EndReason? endReason;
  double countdown = countdownSeconds;
  double elapsed = 0;
  int score = 0;
  int smashedCount = 0;
  int taps = 0;
  int streak = 0;
  int bestStreak = 0;
  int speedLevel = 1;
  double bonusGiven = 0;

  double _spawnTimer = 0.6;
  int _lastSpawn = -1;
  int _lastTickSecond = -1;
  int _countdownBeat = 3;

  void Function(SmashEvent e)? onSmash;
  void Function(int index)? onArmorHit;
  void Function(int index)? onBomb;
  void Function(int index, double added)? onClock;
  void Function(int index)? onReveal;
  void Function(int index)? onPop;
  void Function()? onMiss;
  void Function(int level)? onSpeedUp;
  void Function()? onTick;
  void Function()? onCountdownBeat;
  void Function()? onGo;
  void Function(EndReason reason)? onGameOver;

  double get timeLeft => math.max(0, totalSeconds - elapsed);
  double get progress => (elapsed / level.seconds).clamp(0.0, 1.0);
  double get speed => 1 + level.ramp * progress;
  double get accuracy => taps == 0 ? 0 : smashedCount / taps;

  int get maxAtOnce => (level.maxStart + (level.maxEnd - level.maxStart) * progress).round();

  void update(double dt) {
    switch (phase) {
      case Phase.countdown:
        countdown -= dt;
        final beat = countdown.ceil();
        if (beat < _countdownBeat && beat > 0) {
          _countdownBeat = beat;
          onCountdownBeat?.call();
        }
        if (countdown <= 0) {
          phase = Phase.playing;
          onGo?.call();
        }
        break;
      case Phase.playing:
        elapsed += dt;
        final newLevel = math.min(speedSteps, 1 + (progress * speedSteps).floor());
        if (newLevel != speedLevel) {
          speedLevel = newLevel;
          onSpeedUp?.call(speedLevel);
        }
        _spawn(dt);
        _updateHoles(dt);
        final sec = timeLeft.ceil();
        if (sec <= 5 && sec > 0 && sec != _lastTickSecond) {
          _lastTickSecond = sec;
          onTick?.call();
        }
        if (elapsed >= totalSeconds) _end(EndReason.timeUp);
        break;
      case Phase.over:
        _updateHoles(dt);
        break;
      case Phase.paused:
        break;
    }
    notifyListeners();
  }

  void _end(EndReason reason) {
    phase = Phase.over;
    endReason = reason;
    for (final h in holes) {
      if (h.state != HoleState.smashed) {
        h.state = HoleState.empty;
        h.pop = 0;
      }
    }
    onGameOver?.call(reason);
  }

  void pause() {
    if (phase == Phase.playing) {
      phase = Phase.paused;
      notifyListeners();
    }
  }

  void resume() {
    if (phase == Phase.paused) {
      phase = Phase.playing;
      notifyListeners();
    }
  }

  void _spawn(double dt) {
    _spawnTimer -= dt;
    if (_spawnTimer > 0) return;
    final f = speed;
    _spawnTimer = math.max(level.spawnFloor, (level.spawnStart / f) * (0.75 + _rnd.nextDouble() * 0.6));
    var active = holes.where((h) => h.active).length;
    if (active >= maxAtOnce) return;
    _spawnOne(f);
    active++;
    if (active < maxAtOnce && _rnd.nextDouble() < level.twin) _spawnOne(f);
  }

  void _spawnOne(double f) {
    final free = <int>[
      for (var i = 0; i < holes.length; i++)
        if (!holes[i].active && i != _lastSpawn) i,
    ];
    if (free.isEmpty) return;
    final i = free[_rnd.nextInt(free.length)];
    _lastSpawn = i;
    final h = holes[i];

    // Pick what comes out.
    final bombsUp = holes.where((x) => x.active && x.kind == ItemKind.bomb).length;
    final r = _rnd.nextDouble();
    var kind = ItemKind.building;
    final e1 = level.bomb;
    final e2 = e1 + level.clock;
    final e3 = e2 + level.golden;
    final e4 = e3 + level.armored;
    if (r < e1) {
      if (bombsUp < 2 && elapsed > 3) kind = ItemKind.bomb;
    } else if (r < e2) {
      kind = ItemKind.clock;
    } else if (r < e3) {
      kind = ItemKind.golden;
    } else if (r < e4) {
      kind = ItemKind.armored;
    }

    h
      ..kind = kind
      ..state = HoleState.rising
      ..type = BuildingType.values[_rnd.nextInt(BuildingType.values.length)]
      ..t = 0
      ..age = 0
      ..pop = 0
      ..hitShake = 0
      ..disguised = false
      ..revealed = false
      ..glow = level.bombGlow
      ..hp = kind == ItemKind.armored ? 2 : 1
      ..crackSeed = _rnd.nextInt(1 << 30)
      ..tilt = (_rnd.nextBool() ? 1 : -1) * (0.6 + _rnd.nextDouble() * 0.4);
    h.riseDur = math.max(level.riseFloor, level.riseStart / f);
    h.hideDur = h.riseDur * 1.1;
    var stay = math.max(level.stayFloor, (level.stayStart / f) * (0.85 + _rnd.nextDouble() * 0.4));
    if (kind == ItemKind.golden) stay = math.max(level.stayFloor * 0.9, stay * 0.75);
    if (kind == ItemKind.armored) stay = stay * 1.35;
    if (kind == ItemKind.clock) stay = math.max(level.stayFloor * 1.1, stay * 0.9);
    if (kind == ItemKind.bomb) {
      stay = math.max(level.stayFloor * 0.9, stay * 0.85);
      h.disguised = _rnd.nextDouble() < level.sneaky;
    }
    h.stayDur = stay;
    h.revealAt = h.riseDur + math.min(0.5, stay * 0.45);
    onPop?.call(i);
  }


  static const brokenHold = 0.55;
  static const sinkDur = 0.25;

  void _updateHoles(double dt) {
    for (final h in holes) {
      if (h.active) h.age += dt;
      if (h.kind == ItemKind.bomb && h.disguised && !h.revealed && h.active && h.state != HoleState.smashed && h.age >= h.revealAt) {
        h.revealed = true;
        onReveal?.call(holes.indexOf(h));
      }
      if (h.hitShake > 0) h.hitShake = math.max(0, h.hitShake - dt);
      switch (h.state) {
        case HoleState.empty:
          break;
        case HoleState.rising:
          h.t += dt;
          h.pop = Curves.easeOutBack.transform((h.t / h.riseDur).clamp(0.0, 1.0)).clamp(0.0, 1.08);
          if (h.t >= h.riseDur) {
            h.state = HoleState.up;
            h.t = 0;
            h.pop = 1;
          }
          break;
        case HoleState.up:
          h.t += dt;
          if (h.t >= h.stayDur) {
            h.state = HoleState.hiding;
            h.t = 0;
          }
          break;
        case HoleState.hiding:
          h.t += dt;
          h.pop = 1 - Curves.easeIn.transform((h.t / h.hideDur).clamp(0.0, 1.0));
          if (h.t >= h.hideDur) {
            h.state = HoleState.empty;
            h.pop = 0;
            h.t = 0;
          }
          break;
        case HoleState.smashed:
          h.smashT += dt;
          if (h.smashT > brokenHold) {
            final k = ((h.smashT - brokenHold) / sinkDur).clamp(0.0, 1.0);
            h.pop = 1 - Curves.easeIn.transform(k);
            if (k >= 1) {
              h.state = HoleState.empty;
              h.pop = 0;
            }
          } else {
            h.pop = 1;
          }
          break;
      }
    }
  }

  /// Player tapped hole [index]; [inside] says whether the tap landed on the item.
  void tap(int index, {required bool inside}) {
    if (phase != Phase.playing) return;
    taps++;
    final h = holes[index];
    final hittable = inside &&
        (h.state == HoleState.rising || h.state == HoleState.up || h.state == HoleState.hiding) &&
        h.pop > 0.3;
    if (!hittable) {
      streak = 0;
      onMiss?.call();
      return;
    }

    switch (h.kind) {
      case ItemKind.bomb:
        h.state = HoleState.smashed;
        h.smashT = 0;
        h.pop = 1;
        streak = 0;
        onBomb?.call(index);
        _end(EndReason.bomb);
        return;
      case ItemKind.clock:
        final add = math.min(clockBonus, math.max(0.0, level.maxBonus - bonusGiven));
        totalSeconds += add;
        bonusGiven += add;
        h.state = HoleState.smashed;
        h.smashT = 0;
        h.pop = 1;
        onClock?.call(index, add);
        return;
      case ItemKind.armored:
        if (h.hp > 1) {
          h.hp--;
          h.hitShake = 0.25;
          onArmorHit?.call(index);
          return;
        }
        break;
      default:
        break;
    }
    final points = h.kind == ItemKind.golden ? 3 : 1;
    h.state = HoleState.smashed;
    h.smashT = 0;
    h.pop = 1;
    score += points;
    smashedCount++;
    streak++;
    bestStreak = math.max(bestStreak, streak);
    onSmash?.call(SmashEvent(index, h.type, h.kind, streak, points));
  }
}
