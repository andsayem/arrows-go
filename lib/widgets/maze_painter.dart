import 'dart:math';
import 'package:flutter/material.dart';
import '../models/maze_cell.dart';

class MazePainter extends CustomPainter {
  final List<List<MazeCell>> grid;
  final int rows;
  final int cols;
  final int playerX;
  final int playerY;
  final List<MazeCell> travelTrail;
  final List<MazeCell> solutionPath;
  final bool isHintActive;
  final bool isDarkMode;
  final double pulseVal; // Animate breathing highlights
  final bool isErrorRed;
  final List<Offset> dragPoints;
  final int hitWallX;         // Which cell's wall to wobble
  final int hitWallY;
  final MazeDirection? hitWallDirection;
  final double wallWobble;    // 0.0 → 1.0 animation value

  MazePainter({
    required this.grid,
    required this.rows,
    required this.cols,
    required this.playerX,
    required this.playerY,
    required this.travelTrail,
    required this.solutionPath,
    required this.isHintActive,
    required this.isDarkMode,
    required this.pulseVal,
    required this.isErrorRed,
    required this.dragPoints,
    required this.hitWallX,
    required this.hitWallY,
    required this.hitWallDirection,
    required this.wallWobble,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / cols;
    final cellHeight = size.height / rows;

    // Color systems
    final wallColor = isDarkMode ? const Color(0xffdfcca1) : const Color(0xff6B4F3A);
    final arrowColor = isDarkMode ? const Color(0xff9e8265) : const Color(0xffa88c75);

    // 1. Paint cell backgrounds, start/finish tags, and directional chevrons
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final cell = grid[y][x];
        final rect = Rect.fromLTWH(x * cellWidth, y * cellHeight, cellWidth, cellHeight);
        final center = Offset(rect.left + cellWidth / 2, rect.top + cellHeight / 2);

        // Highlight Start and Finish nodes
        if (cell.isStart) {
          final startPaint = Paint()
            ..color = const Color(0xff2d5a27).withOpacity(0.08)
            ..style = PaintingStyle.fill;
          canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), startPaint);
        } else if (cell.isFinish) {
          final finishPaint = Paint()
            ..color = const Color(0xffff4b5c).withOpacity(0.12)
            ..style = PaintingStyle.fill;
          canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), finishPaint);
        }

        // --- Arrow directions are hidden to increase game difficulty! ---
        // _drawDirectionChevron(canvas, center, cell.arrowDirection, cellWidth * 0.28, arrowColor);
      }
    }

    // 2. Draw Solver Hint Path (Golden glow)
    if (isHintActive && solutionPath.isNotEmpty) {
      final hintPaint = Paint()
        ..color = Colors.amber.withOpacity(0.2 + 0.15 * pulseVal)
        ..strokeWidth = cellWidth * 0.35
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final hintPath = Path();
      final firstCenter = Offset(
        (solutionPath.first.x + 0.5) * cellWidth,
        (solutionPath.first.y + 0.5) * cellHeight,
      );
      hintPath.moveTo(firstCenter.dx, firstCenter.dy);

      for (int i = 1; i < solutionPath.length; i++) {
        final center = Offset(
          (solutionPath[i].x + 0.5) * cellWidth,
          (solutionPath[i].y + 0.5) * cellHeight,
        );
        hintPath.lineTo(center.dx, center.dy);
      }
      canvas.drawPath(hintPath, hintPaint);
    }

    // 3. Draw Player Glowing Trail (Neon cyan pathway)
    if (travelTrail.isNotEmpty) {
      final trailPaint = Paint()
        ..color = const Color(0xff00f2fe).withOpacity(0.35)
        ..strokeWidth = cellWidth * 0.25
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final trailPath = Path();
      final startCenter = Offset(
        (travelTrail.first.x + 0.5) * cellWidth,
        (travelTrail.first.y + 0.5) * cellHeight,
      );
      trailPath.moveTo(startCenter.dx, startCenter.dy);

      for (int i = 1; i < travelTrail.length; i++) {
        final center = Offset(
          (travelTrail[i].x + 0.5) * cellWidth,
          (travelTrail[i].y + 0.5) * cellHeight,
        );
        trailPath.lineTo(center.dx, center.dy);
      }
      canvas.drawPath(trailPath, trailPaint);
    }

    // 4. Draw Wavy/Crooked Finger Touch Trail (Aka Baka real-time trail under finger)
    if (dragPoints.length > 1) {
      final fingerPaint = Paint()
        ..color = Colors.orangeAccent.withOpacity(0.65)
        ..strokeWidth = 3.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final fingerPath = Path();
      fingerPath.moveTo(dragPoints.first.dx, dragPoints.first.dy);

      for (int i = 1; i < dragPoints.length; i++) {
        // Draw crooked/wavy displacement using sin calculations
        final double wavyOffset = sin(i * 0.75) * 4.0;
        fingerPath.lineTo(
          dragPoints[i].dx + wavyOffset,
          dragPoints[i].dy + wavyOffset,
        );
      }
      canvas.drawPath(fingerPath, fingerPaint);
    }

    // 5. Draw Maze Walls (Labyrinth mesh)
    final wallPaint = Paint()
      ..color = wallColor
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final cell = grid[y][x];
        final left = x * cellWidth;
        final right = (x + 1) * cellWidth;
        final top = y * cellHeight;
        final bottom = (y + 1) * cellHeight;

        // Up wall
        if (cell.walls[MazeDirection.up]!) {
          _drawWall(canvas, Offset(left, top), Offset(right, top),
              wallPaint, x, y, MazeDirection.up, false);
        }
        // Down wall
        if (cell.walls[MazeDirection.down]!) {
          _drawWall(canvas, Offset(left, bottom), Offset(right, bottom),
              wallPaint, x, y, MazeDirection.down, false);
        }
        // Left wall
        if (cell.walls[MazeDirection.left]!) {
          _drawWall(canvas, Offset(left, top), Offset(left, bottom),
              wallPaint, x, y, MazeDirection.left, true);
        }
        // Right wall
        if (cell.walls[MazeDirection.right]!) {
          _drawWall(canvas, Offset(right, top), Offset(right, bottom),
              wallPaint, x, y, MazeDirection.right, true);
        }
      }
    }

    // 6. Draw Start Orbs & Finish Icons
    final startCenter = Offset(cellWidth / 2, cellHeight / 2);
    final finishCenter = Offset((cols - 0.5) * cellWidth, (rows - 0.5) * cellHeight);

    // Green start node
    final startOrbPaint = Paint()
      ..color = const Color(0xff2d5a27)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(startCenter, min(cellWidth, cellHeight) * 0.12, startOrbPaint);

    // Red finish node
    final finishOrbPaint = Paint()
      ..color = const Color(0xffff4b5c)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(finishCenter, min(cellWidth, cellHeight) * 0.14, finishOrbPaint);

    // 7. Draw Player avatar with double ring glow!
    final playerCenter = Offset((playerX + 0.5) * cellWidth, (playerY + 0.5) * cellHeight);
    final playerRadius = min(cellWidth, cellHeight) * 0.28;

    // Glowing halo (Flashing red on error!)
    final glowPaint = Paint()
      ..color = isErrorRed 
          ? Colors.redAccent.withOpacity(0.5 + 0.2 * pulseVal)
          : const Color(0xff00f2fe).withOpacity(0.3 + 0.15 * pulseVal)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(playerCenter, playerRadius * (isErrorRed ? 1.6 : 1.35), glowPaint);

    // Solid inner core (Turns red on error!)
    final corePaint = Paint()
      ..color = isErrorRed ? Colors.redAccent : const Color(0xff00f2fe)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(playerCenter, playerRadius * 0.85, corePaint);

    final coreOutlinePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(playerCenter, playerRadius * 0.85, coreOutlinePaint);
  }

  /// Draws a wall segment — wavy/crooked if this is the hit wall, straight otherwise.
  void _drawWall(Canvas canvas, Offset from, Offset to, Paint basePaint,
      int cx, int cy, MazeDirection dir, bool isVertical) {
    final isHit = cx == hitWallX && cy == hitWallY && dir == hitWallDirection;

    if (!isHit || wallWobble <= 0) {
      canvas.drawLine(from, to, basePaint);
      return;
    }

    // Wavy hit wall — draw as sine-wave path
    final hitPaint = Paint()
      ..color = Colors.redAccent.withOpacity(0.6 + 0.4 * wallWobble)
      ..strokeWidth = 3.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const segments = 12;
    final amplitude = 5.0 * wallWobble; // wobble grows with animation
    final path = Path();
    path.moveTo(from.dx, from.dy);

    for (int i = 1; i <= segments; i++) {
      final t = i / segments;
      final sineOffset = sin(t * pi * 3) * amplitude;
      final px = from.dx + (to.dx - from.dx) * t + (isVertical ? sineOffset : 0);
      final py = from.dy + (to.dy - from.dy) * t + (isVertical ? 0 : sineOffset);
      path.lineTo(px, py);
    }
    canvas.drawPath(path, hitPaint);
  }

  void _drawDirectionChevron(Canvas canvas, Offset center, MazeDirection direction, double size, Color color) {
    final chevronPaint = Paint()
      ..color = color.withOpacity(0.18)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final half = size / 2;

    switch (direction) {
      case MazeDirection.up:
        path.moveTo(center.dx - half, center.topOffset(half / 2));
        path.lineTo(center.dx, center.topOffset(-half / 2));
        path.lineTo(center.dx + half, center.topOffset(half / 2));
        break;
      case MazeDirection.down:
        path.moveTo(center.dx - half, center.topOffset(-half / 2));
        path.lineTo(center.dx, center.topOffset(half / 2));
        path.lineTo(center.dx + half, center.topOffset(-half / 2));
        break;
      case MazeDirection.left:
        path.moveTo(center.leftOffset(half / 2), center.dy - half);
        path.lineTo(center.leftOffset(-half / 2), center.dy);
        path.lineTo(center.leftOffset(half / 2), center.dy + half);
        break;
      case MazeDirection.right:
        path.moveTo(center.leftOffset(-half / 2), center.dy - half);
        path.lineTo(center.leftOffset(half / 2), center.dy);
        path.lineTo(center.leftOffset(-half / 2), center.dy + half);
        break;
    }
    canvas.drawPath(path, chevronPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

extension OffsetExt on Offset {
  double topOffset(double val) => dy + val;
  double leftOffset(double val) => dx + val;
}
