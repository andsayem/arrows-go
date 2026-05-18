class LevelConfig {
  final int levelNumber;
  final int rows;
  final int cols;
  final int timeLimitSeconds;
  final int targetMoves;
  final int coinReward;

  LevelConfig({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.timeLimitSeconds,
    required this.targetMoves,
    required this.coinReward,
  });

  String get difficulty {
    if (cols <= 10) return "Easy";
    if (cols <= 15) return "Medium";
    return "Hard";
  }

  /// Procedural configuration generator to scale up to 100+ levels cleanly!
  factory LevelConfig.generate(int levelNumber) {
    int rows, cols;
    int timeLimit;
    int targetMoves;
    int coins;

    if (levelNumber <= 20) {
      // Easy levels: 10x10
      rows = 10;
      cols = 10;
      timeLimit = 180 - (levelNumber * 2); // 3 mins decreasing
      targetMoves = 25 + levelNumber;
      coins = 50;
    } else if (levelNumber <= 60) {
      // Medium levels: 15x15
      rows = 15;
      cols = 15;
      timeLimit = 300 - ((levelNumber - 20) * 3); // 5 mins decreasing
      targetMoves = 45 + (levelNumber - 20);
      coins = 100;
    } else {
      // Hard levels: 20x20
      rows = 20;
      cols = 20;
      timeLimit = 420 - ((levelNumber - 60) * 4); // 7 mins decreasing
      targetMoves = 75 + (levelNumber - 60);
      coins = 200;
    }

    // Keep constraints reasonable
    if (timeLimit < 90) timeLimit = 90;

    return LevelConfig(
      levelNumber: levelNumber,
      rows: rows,
      cols: cols,
      timeLimitSeconds: timeLimit,
      targetMoves: targetMoves,
      coinReward: coins,
    );
  }
}
