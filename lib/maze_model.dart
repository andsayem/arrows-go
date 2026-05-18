import 'dart:math';
import 'package:flutter/material.dart';

enum ArrowDirection { up, down, left, right }

class SnakePath {
  final String id;
  final List<Point<int>> points; // Winding coordinates: points.first is tail, points.last is head!
  final ArrowDirection direction; // Exit direction of the head
  
  bool isFlying = false;
  bool isShaking = false;
  bool isHinted = false;

  SnakePath({
    required this.id,
    required this.points,
    required this.direction,
  });

  Point<int> get head => points.last;
  Point<int> get tail => points.first;

  SnakePath copyWith({
    String? id,
    List<Point<int>>? points,
    ArrowDirection? direction,
  }) {
    return SnakePath(
      id: id ?? this.id,
      points: points ?? this.points,
      direction: direction ?? this.direction,
    );
  }
}

class GameTheme {
  final String name;
  final Color backgroundColor;
  final Color arrowColor;
  final Color arrowOutlineColor;
  final Color gridBgColor;
  final Color accentColor;
  final Color textColor;
  final Color progressTrackColor;

  GameTheme({
    required this.name,
    required this.backgroundColor,
    required this.arrowColor,
    required this.arrowOutlineColor,
    required this.gridBgColor,
    required this.accentColor,
    required this.textColor,
    required this.progressTrackColor,
  });
}

final List<GameTheme> gameThemes = [
  GameTheme(
    name: 'Vanilla Cocoa',
    backgroundColor: const Color(0xfff5eedc),
    arrowColor: const Color(0xff8c6239),
    arrowOutlineColor: const Color(0xff704c27),
    gridBgColor: const Color(0xffebdcb9),
    accentColor: const Color(0xffe65100),
    textColor: const Color(0xff5c3e21),
    progressTrackColor: const Color(0xffdfcca1),
  ),
  GameTheme(
    name: 'Cyberpunk Neon',
    backgroundColor: const Color(0xff060b13),
    arrowColor: const Color(0xff00f2fe),
    arrowOutlineColor: const Color(0xff00a8cc),
    gridBgColor: const Color(0xff101a26),
    accentColor: const Color(0xfff107a3),
    textColor: Colors.white70,
    progressTrackColor: const Color(0xff1b2a3a),
  ),
  GameTheme(
    name: 'Forest Sanctuary',
    backgroundColor: const Color(0xffe0ebdf),
    arrowColor: const Color(0xff2d5a27),
    arrowOutlineColor: const Color(0xff1b3d16),
    gridBgColor: const Color(0xffc5d8c3),
    accentColor: const Color(0xffd4af37),
    textColor: const Color(0xff1d3c19),
    progressTrackColor: const Color(0xffb5ccb2),
  ),
  GameTheme(
    name: 'Sunset Crimson',
    backgroundColor: const Color(0xff1c0f24),
    arrowColor: const Color(0xffff4b5c),
    arrowOutlineColor: const Color(0xffd32638),
    gridBgColor: const Color(0xff2d1d36),
    accentColor: const Color(0xffffb400),
    textColor: Colors.white,
    progressTrackColor: const Color(0xff3f2d4a),
  ),
];

class LevelGenerator {
  /// Procedural builder of winding snake paths.
  /// Uses a generate-and-test pattern backed by a fast backtracking solver to guarantee 100% solvability.
  static List<SnakePath> generateSnakeLevel({required int rows, required int cols}) {
    final random = Random();

    while (true) {
      final List<SnakePath> snakes = [];
      final grid = List.generate(rows, (_) => List<bool>.generate(cols, (_) => false));
      int snakeId = 0;

      // Fill grid using random walk snake paths
      for (int attempt = 0; attempt < 100; attempt++) {
        final List<Point<int>> emptyCells = [];
        for (int r = 0; r < rows; r++) {
          for (int c = 0; c < cols; c++) {
            if (!grid[r][c]) {
              emptyCells.add(Point(c, r));
            }
          }
        }
        if (emptyCells.isEmpty) break;

        final start = emptyCells[random.nextInt(emptyCells.length)];
        
        // Random walk length between 1 and 3 (makes gorgeous winding paths)
        final length = random.nextInt(3) + 1; // 1 to 3 segments long
        final List<Point<int>> pathPoints = [start];
        grid[start.y][start.x] = true;

        Point<int> current = start;
        for (int step = 0; step < length - 1; step++) {
          final neighbors = [
            Point(current.x + 1, current.y),
            Point(current.x - 1, current.y),
            Point(current.x, current.y + 1),
            Point(current.x, current.y - 1),
          ].where((p) => p.x >= 0 && p.x < cols && p.y >= 0 && p.y < rows && !grid[p.y][p.x]).toList();

          if (neighbors.isEmpty) break;
          final next = neighbors[random.nextInt(neighbors.length)];
          pathPoints.add(next);
          grid[next.y][next.x] = true;
          current = next;
        }

        // Determine natural exit direction for the head (pathPoints.last)
        final directions = [
          ArrowDirection.up,
          ArrowDirection.down,
          ArrowDirection.left,
          ArrowDirection.right,
        ];
        
        // Prefer natural alignment along the last step
        if (pathPoints.length > 1) {
          final lastSeg = pathPoints.last - pathPoints[pathPoints.length - 2];
          if (lastSeg.x > 0) directions.insert(0, ArrowDirection.right);
          if (lastSeg.x < 0) directions.insert(0, ArrowDirection.left);
          if (lastSeg.y > 0) directions.insert(0, ArrowDirection.down);
          if (lastSeg.y < 0) directions.insert(0, ArrowDirection.up);
        }

        final exitDirection = directions[random.nextInt(directions.length)];

        snakes.add(SnakePath(
          id: 'snake_${snakeId++}',
          points: pathPoints,
          direction: exitDirection,
        ));
      }

      // Check if the generated board contains a solid number of segments and is 100% solvable
      final minSnakesCount = (rows * cols * 0.42).round();
      if (snakes.length >= minSnakesCount && isSolvable(snakes, rows, cols)) {
        return snakes;
      }
    }
  }

  static bool isSolvable(List<SnakePath> snakes, int rows, int cols) {
    final activeSnakes = List<SnakePath>.from(snakes);

    while (activeSnakes.isNotEmpty) {
      bool solvedAny = false;
      for (int i = 0; i < activeSnakes.length; i++) {
        final snake = activeSnakes[i];
        if (!isSnakeBlocked(snake, activeSnakes, rows, cols)) {
          activeSnakes.removeAt(i);
          solvedAny = true;
          break; // Restart loop to check newly unlocked snakes
        }
      }
      if (!solvedAny) {
        return false; // Stalled in a deadlock
      }
    }
    return true; // Guaranteed solvable!
  }

  static bool isSnakeBlocked(SnakePath snake, List<SnakePath> allSnakes, int rows, int cols) {
    int dx = 0, dy = 0;
    switch (snake.direction) {
      case ArrowDirection.up:
        dy = -1;
        break;
      case ArrowDirection.down:
        dy = 1;
        break;
      case ArrowDirection.left:
        dx = -1;
        break;
      case ArrowDirection.right:
        dx = 1;
        break;
    }

    int checkX = snake.head.x + dx;
    int checkY = snake.head.y + dy;

    // Travel from head towards exit edge
    while (checkX >= 0 && checkX < cols && checkY >= 0 && checkY < rows) {
      // If any other active snake occupies this cell, path is blocked!
      for (final other in allSnakes) {
        if (other.id == snake.id) continue;
        if (other.points.any((p) => p.x == checkX && p.y == checkY)) {
          return true;
        }
      }
      checkX += dx;
      checkY += dy;
    }
    return false; // Path is clear to the exit edge!
  }
}
