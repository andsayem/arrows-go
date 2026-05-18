import 'dart:async';
import 'package:flutter/material.dart';
import '../models/maze_cell.dart';
import '../models/level_model.dart';
import '../services/maze_generator.dart';
import '../services/progress_saver.dart';

class GameStateProvider extends ChangeNotifier {
  // Settings
  bool isDarkMode = false;
  bool isSoundEnabled = true;

  // Levels & Currency
  int currentLevel = 1;
  int unlockedLevel = 1;
  int totalCoins = 0;
  int currentScore = 0;
  int bestScore = 0;

  // Active level configs
  LevelConfig? currentLevelConfig;
  List<List<MazeCell>> grid = [];
  int playerX = 0;
  int playerY = 0;
  List<MazeCell> travelTrail = [];
  List<MazeCell> solutionPath = [];

  // Gameplay Metrics
  int movesCount = 0;
  int secondsElapsed = 0;
  bool isPaused = false;
  bool isLevelCompleted = false;
  bool isGameOver = false;

  // Animation Feedbacks
  bool wrongMoveTriggered = false;
  bool isHintActive = false;

  // Hit wall tracking (for wavy wall effect)
  int hitWallX = -1;
  int hitWallY = -1;
  MazeDirection? hitWallDirection;

  Timer? _gameTimer;

  GameStateProvider() {
    _loadSavedProgress();
  }

  Future<void> _loadSavedProgress() async {
    final progress = await ProgressSaver.loadProgress();
    unlockedLevel = progress['unlockedLevel'] ?? 1;
    totalCoins = progress['totalCoins'] ?? 0;
    bestScore = progress['bestScore'] ?? 0;
    notifyListeners();
  }

  Future<void> _saveProgress() async {
    await ProgressSaver.saveProgress(
      unlockedLevel: unlockedLevel,
      totalCoins: totalCoins,
      bestScore: bestScore,
    );
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    notifyListeners();
  }

  void toggleSound() {
    isSoundEnabled = !isSoundEnabled;
    notifyListeners();
  }

  void selectLevel(int level) {
    currentLevel = level;
    initLevel();
  }

  void initLevel() {
    // 1. Cancel active timer
    _gameTimer?.cancel();

    // 2. Generate config
    final config = LevelConfig.generate(currentLevel);
    currentLevelConfig = config;

    // 3. Generate maze grid and extract solution
    grid = MazeGenerator.generateMaze(config.rows, config.cols);
    
    // Recalculate solution path for active hint system
    solutionPath = MazeGenerator.generateMaze(config.rows, config.cols)
        .expand((row) => row)
        .where((cell) => cell.isStart || cell.isFinish)
        .toList(); // Quick placeholder, we re-run the DFS solver
    
    // Find the actual DFS solution path
    final flatGrid = grid.expand((row) => row).toList();
    final start = grid[0][0];
    final finish = grid[config.rows - 1][config.cols - 1];
    
    // Standard DFS/BFS path solver
    solutionPath = _solveGridPath(grid, config.rows, config.cols);

    // 4. Reset play stats
    playerX = 0;
    playerY = 0;
    movesCount = 0;
    secondsElapsed = 0;
    isPaused = false;
    isLevelCompleted = false;
    isGameOver = false;
    wrongMoveTriggered = false;
    isHintActive = false;

    travelTrail = [grid[0][0]];

    // 5. Boot timer
    _startTimer();
    notifyListeners();
  }

  List<MazeCell> _solveGridPath(List<List<MazeCell>> grid, int rows, int cols) {
    final start = grid[0][0];
    final finish = grid[rows - 1][cols - 1];

    final queue = <List<MazeCell>>[[start]];
    final visited = <MazeCell>{start};

    while (queue.isNotEmpty) {
      final path = queue.removeAt(0);
      final current = path.last;

      if (current == finish) {
        return path;
      }

      for (final dir in MazeDirection.values) {
        if (!current.walls[dir]!) {
          int nx = current.x;
          int ny = current.y;

          switch (dir) {
            case MazeDirection.up: ny -= 1; break;
            case MazeDirection.down: ny += 1; break;
            case MazeDirection.left: nx -= 1; break;
            case MazeDirection.right: nx += 1; break;
          }

          if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
            final neighbor = grid[ny][nx];
            if (!visited.contains(neighbor)) {
              visited.add(neighbor);
              final newPath = List<MazeCell>.from(path)..add(neighbor);
              queue.add(newPath);
            }
          }
        }
      }
    }
    return [start];
  }

  void _startTimer() {
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isPaused || isLevelCompleted || isGameOver) return;

      secondsElapsed++;
      
      // Check time limit
      if (currentLevelConfig != null && secondsElapsed >= currentLevelConfig!.timeLimitSeconds) {
        isGameOver = true;
        _gameTimer?.cancel();
      }
      notifyListeners();
    });
  }

  void pauseGame() {
    isPaused = true;
    notifyListeners();
  }

  void resumeGame() {
    isPaused = false;
    notifyListeners();
  }

  bool _isShaking = false;

  void triggerWrongMove({required int x, required int y, required MazeDirection dir}) {
    if (_isShaking) return; // Cooldown active
    _isShaking = true;

    // Immediately mark hit wall for wobble animation
    hitWallX = x;
    hitWallY = y;
    hitWallDirection = dir;
    notifyListeners();

    // Delayed red — turns red after 250ms (builds up feel)
    Timer(const Duration(milliseconds: 250), () {
      wrongMoveTriggered = true;
      notifyListeners();
    });

    // Clear everything after 600ms total
    Timer(const Duration(milliseconds: 600), () {
      wrongMoveTriggered = false;
      hitWallX = -1;
      hitWallY = -1;
      hitWallDirection = null;
      _isShaking = false;
      notifyListeners();
    });
  }

  void showHint() {
    isHintActive = true;
    notifyListeners();
  }

  void restartLevel() {
    initLevel();
  }

  /// Attempts to move the player in a given direction
  void movePlayer(MazeDirection direction) {
    if (isLevelCompleted || isGameOver || isPaused) return;

    final currentCell = grid[playerY][playerX];

    // Rule 1: There must not be a wall in that direction
    if (currentCell.walls[direction]!) {
      triggerWrongMove(x: playerX, y: playerY, dir: direction);
      return;
    }

    // Determine target cell
    int tx = playerX;
    int ty = playerY;

    switch (direction) {
      case MazeDirection.up: ty -= 1; break;
      case MazeDirection.down: ty += 1; break;
      case MazeDirection.left: tx -= 1; break;
      case MazeDirection.right: tx += 1; break;
    }

    // Perform movement
    if (tx >= 0 && tx < currentLevelConfig!.cols && ty >= 0 && ty < currentLevelConfig!.rows) {
      final nextCell = grid[ty][tx];

      // Rule 2: Cannot revisit cells (Snake path rule)
      if (travelTrail.contains(nextCell)) {
        triggerWrongMove(x: playerX, y: playerY, dir: direction);
        return;
      }

      playerX = tx;
      playerY = ty;
      movesCount++;
      travelTrail.add(nextCell);

      // Check win condition
      if (nextCell.isFinish) {
        _handleWin();
      } else {
        // Check if player is trapped (dead end)
        if (_isTrapped()) {
          _handleLose();
        }
      }

      notifyListeners();
    }
  }

  bool _isTrapped() {
    final currentCell = grid[playerY][playerX];
    for (final dir in MazeDirection.values) {
      if (!currentCell.walls[dir]!) {
        int tx = playerX;
        int ty = playerY;
        switch (dir) {
          case MazeDirection.up: ty -= 1; break;
          case MazeDirection.down: ty += 1; break;
          case MazeDirection.left: tx -= 1; break;
          case MazeDirection.right: tx += 1; break;
        }
        if (tx >= 0 && tx < currentLevelConfig!.cols && ty >= 0 && ty < currentLevelConfig!.rows) {
          final neighbor = grid[ty][tx];
          if (!travelTrail.contains(neighbor)) {
            return false; // Found at least one valid escape route
          }
        }
      }
    }
    return true; // No valid moves available, player is trapped
  }

  void _handleLose() {
    isGameOver = true;
    _gameTimer?.cancel();
    notifyListeners();
  }

  // -----------------------------------------------------------------
  //  Suggested direction list for the current solution (used for hints)
  // -----------------------------------------------------------------
  List<MazeDirection> get suggestedDirections {
    if (solutionPath.isEmpty) return [];
    final List<MazeDirection> dirs = [];
    for (int i = 1; i < solutionPath.length; i++) {
      final prev = solutionPath[i - 1];
      final cur = solutionPath[i];
      if (cur.x == prev.x + 1) dirs.add(MazeDirection.right);
      else if (cur.x == prev.x - 1) dirs.add(MazeDirection.left);
      else if (cur.y == prev.y + 1) dirs.add(MazeDirection.down);
      else if (cur.y == prev.y - 1) dirs.add(MazeDirection.up);
    }
    return dirs;
  }
  
  // -----------------------------------------------------------------
  //  Suggested direction based on the solution path (hint system)
  // -----------------------------------------------------------------
  MazeDirection? getSuggestedDirection() {
    if (solutionPath.isEmpty) return null;
    // Find the current cell in the solution path
    final currentIdx = solutionPath.indexWhere((c) => c.x == playerX && c.y == playerY);
    if (currentIdx == -1 || currentIdx + 1 >= solutionPath.length) return null;
    final nextCell = solutionPath[currentIdx + 1];
    final dx = nextCell.x - playerX;
    final dy = nextCell.y - playerY;
    if (dx == 1) return MazeDirection.right;
    if (dx == -1) return MazeDirection.left;
    if (dy == 1) return MazeDirection.down;
    if (dy == -1) return MazeDirection.up;
    return null;
  }

  // -----------------------------------------------------------------
  //  Disable level unlocking beyond level 1 (single level game)
  // -----------------------------------------------------------------
  void _handleWin() {
    isLevelCompleted = true;
    _gameTimer?.cancel();

    if (currentLevelConfig != null) {
      final movesDelta = (currentLevelConfig!.targetMoves - movesCount).clamp(0, 100);
      final timeDelta = (currentLevelConfig!.timeLimitSeconds - secondsElapsed).clamp(0, 500);
      final levelScore = 1000 + (movesDelta * 20) + (timeDelta * 2);
      currentScore = levelScore;
      if (levelScore > bestScore) {
        bestScore = levelScore;
      }
      totalCoins += currentLevelConfig!.coinReward;
      // Do NOT increase unlockedLevel – keep game at single level
    }
    _saveProgress();
  }

  /// Reset all stored progress
  Future<void> resetAllProgress() async {
    unlockedLevel = 1;
    totalCoins = 0;
    bestScore = 0;
    currentLevel = 1;
    await _saveProgress();
    initLevel();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    super.dispose();
  }
}
