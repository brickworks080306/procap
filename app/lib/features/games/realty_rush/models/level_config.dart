import 'dart:math' as math;

import 'property.dart';

/// How hard a day's level is: its grid and how many seconds each piece gets. Never shown to the player.
enum Difficulty {
  easy(3, 3, 5.0),
  moderate(4, 4, 4.0);

  const Difficulty(this.cols, this.rows, this.secondsPerPiece);

  final int cols;
  final int rows;
  final double secondsPerPiece;

  /// Monday to Sunday; the same pattern every week. No hard days: players found them too hard to enjoy.
  static const week = [easy, moderate, easy, moderate, easy, moderate, moderate];

  static Difficulty forDate(DateTime date) => week[date.weekday - 1];
}

/// One level: grid size, timer and the property shown. Its difficulty comes from the day it is played.
class LevelConfig {
  final int level;
  final Difficulty difficulty;
  final int cols;
  final int rows;
  final int seconds;
  final Property property;
  final int price;

  const LevelConfig._(
      this.level, this.difficulty, this.cols, this.rows, this.seconds, this.property, this.price);

  int get cells => cols * rows;

  /// Coins to buy a hint (auto-places one tile).
  int get hintCost => 25 + difficulty.index * 10;

  /// Seconds granted by one "add time" purchase.
  int get extraSeconds => math.max(15, (seconds * 0.3).round());

  /// Price of the n-th (0-based) time extension within a single attempt.
  int extendCost(int usedSoFar) => 40 + usedSoFar * 30 + difficulty.index * 10;

  String get gridLabel => '$cols×$rows';

  factory LevelConfig.forLevel(int level, Difficulty difficulty) {
    final seconds = (difficulty.cols * difficulty.rows * difficulty.secondsPerPiece + 8).round();
    return LevelConfig._(level, difficulty, difficulty.cols, difficulty.rows, seconds, Property.forLevel(level), priceFor(level));
  }

  /// A level's sale value. Later laps through the portfolio are "renovated" and worth more.
  static int priceFor(int level) {
    final lap = (level - 1) ~/ Property.all.length;
    return (Property.forLevel(level).price * (1 + lap * 0.35)).round();
  }

  /// The level as played on [date].
  factory LevelConfig.forDay(int level, DateTime date) => LevelConfig.forLevel(level, Difficulty.forDate(date));
  /// 1–3 stars from the share of the timer left on completion.
  static int starsFor(double timeLeft, int total) {
    final f = timeLeft / total;
    if (f >= 0.5) return 3;
    if (f >= 0.2) return 2;
    return 1;
  }

  /// Coins earned for finishing a level.
  int rewardFor(double timeLeft, int streak) {
    final base = 20 + cells * 2 + (timeLeft * 0.5).round();
    final mult = 1 + 0.1 * math.min(streak, 5);
    return (base * mult).round();
  }
}
