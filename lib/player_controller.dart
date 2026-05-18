import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'maze_model.dart';

class GameController extends ChangeNotifier {
  int level = 1;
  int rows = 3;
  int cols = 3;
  
  List<SnakePath> snakes = [];
  int totalSnakesCount = 0;
  int lives = 3;
  int themeIndex = 0;
  bool levelComplete = false;
  bool gameOver = false;

  // Active animating elements in the UI
  SnakePath? animatingShakeSnake;
  SnakePath? animatingFlightSnake;

  GameController() {
    initLevel();
  }

  GameTheme get currentTheme => gameThemes[themeIndex];

  void initLevel() {
    // Dynamically scale grid size based on level
    if (level <= 3) {
      rows = 4;
      cols = 4;
    } else if (level <= 7) {
      rows = 5;
      cols = 5;
    } else {
      rows = 6;
      cols = 6;
    }

    snakes = LevelGenerator.generateSnakeLevel(rows: rows, cols: cols);
    totalSnakesCount = snakes.length;
    lives = 3;
    levelComplete = false;
    gameOver = false;
    animatingShakeSnake = null;
    animatingFlightSnake = null;
    notifyListeners();
  }

  void nextLevel() {
    level++;
    initLevel();
  }

  void restartLevel() {
    initLevel();
  }

  void cycleTheme() {
    themeIndex = (themeIndex + 1) % gameThemes.length;
    notifyListeners();
  }

  /// Triggered when the user taps at a specific grid coordinate
  void tapCell(int x, int y) {
    if (levelComplete || gameOver || animatingFlightSnake != null || animatingShakeSnake != null) return;

    // Find the snake path occupying this cell
    final tappedSnake = snakes.firstWhere(
      (s) => s.points.any((p) => p.x == x && p.y == y),
      orElse: () => SnakePath(id: '', points: [], direction: ArrowDirection.up),
    );

    if (tappedSnake.id.isEmpty) return; // Tap on empty space

    // Reset hints
    for (var s in snakes) {
      s.isHinted = false;
    }

    if (LevelGenerator.isSnakeBlocked(tappedSnake, snakes, rows, cols)) {
      // Path is blocked: trigger bump-and-shake animation and decrease a life
      tappedSnake.isShaking = true;
      animatingShakeSnake = tappedSnake;
      lives = max(0, lives - 1);
      
      if (lives == 0) {
        gameOver = true;
      }
      
      notifyListeners();

      Timer(const Duration(milliseconds: 300), () {
        tappedSnake.isShaking = false;
        animatingShakeSnake = null;
        notifyListeners();
      });
    } else {
      // Path is clear: trigger exit flight animation
      tappedSnake.isFlying = true;
      animatingFlightSnake = tappedSnake;
      notifyListeners();

      Timer(const Duration(milliseconds: 300), () {
        snakes.removeWhere((s) => s.id == tappedSnake.id);
        animatingFlightSnake = null;
        
        if (snakes.isEmpty) {
          levelComplete = true;
        }
        notifyListeners();
      });
    }
  }

  /// AI Hint Finder: highlights a currently solvable (unblocked) snake
  void showHint() {
    if (levelComplete || gameOver || animatingFlightSnake != null || animatingShakeSnake != null) return;

    // Reset old hints
    for (var s in snakes) {
      s.isHinted = false;
    }

    // Find the first solvable snake path
    SnakePath? solvable;
    for (var s in snakes) {
      if (!LevelGenerator.isSnakeBlocked(s, snakes, rows, cols)) {
        solvable = s;
        break;
      }
    }

    if (solvable != null) {
      solvable.isHinted = true;
      notifyListeners();
    }
  }

  double get progressPercentage {
    if (totalSnakesCount == 0) return 0.0;
    final cleared = totalSnakesCount - snakes.length;
    return cleared / totalSnakesCount;
  }
}
