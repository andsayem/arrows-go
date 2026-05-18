import 'dart:math';
import 'package:flutter/material.dart';
import 'maze_model.dart';
import 'player_controller.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameController _controller;
  
  // Animation controllers hosted inside the state for 60fps performance
  late AnimationController _shakeController;
  late AnimationController _flightController;
  late AnimationController _hintController;

  @override
  void initState() {
    super.initState();
    _controller = GameController();
    _controller.addListener(_onControllerStateChanged);

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _flightController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  void _onControllerStateChanged() {
    if (_controller.animatingShakeSnake != null && !_shakeController.isAnimating) {
      _shakeController.forward(from: 0.0);
    }
    if (_controller.animatingFlightSnake != null && !_flightController.isAnimating) {
      _flightController.forward(from: 0.0);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerStateChanged);
    _controller.dispose();
    _shakeController.dispose();
    _flightController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = _controller.currentTheme;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(theme),
            _buildSubHeader(theme),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildGameBoard(theme),
                ),
              ),
            ),
            _buildFooter(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(GameTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: theme.textColor.withOpacity(0.8),
              size: 20,
            ),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          
          Text(
            "May 18, 2026",
            style: TextStyle(
              color: theme.textColor,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              fontFamily: 'serif',
            ),
          ),

          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  Icons.palette_outlined,
                  color: theme.textColor.withOpacity(0.8),
                  size: 24,
                ),
                onPressed: () {
                  _controller.cycleTheme();
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.settings_outlined,
                  color: theme.textColor.withOpacity(0.8),
                  size: 24,
                ),
                onPressed: () {
                  _showSettingsDialog(theme);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubHeader(GameTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Hearts / lives
          Row(
            children: List.generate(3, (index) {
              final active = index < _controller.lives;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.water_drop,
                  color: active ? const Color(0xff4fc3f7) : theme.textColor.withOpacity(0.15),
                  size: 26,
                ),
              );
            }),
          ),

          // Completion Progress Star Slider
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: theme.progressTrackColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth * _controller.progressPercentage;
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: width,
                          height: 12,
                          decoration: BoxDecoration(
                            color: theme.arrowColor.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    right: 0,
                    child: Text(
                      "${(_controller.progressPercentage * 100).toInt()}%",
                      style: TextStyle(
                        color: theme.textColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // AI hints
          GestureDetector(
            onTap: () {
              _controller.showHint();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.gridBgColor.withOpacity(0.6),
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.arrowColor.withOpacity(0.15),
                  width: 1,
                ),
              ),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    color: theme.textColor.withOpacity(0.8),
                    size: 24,
                  ),
                  Container(
                    padding: const EdgeInsets.all(2.0),
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      'AD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 6,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameBoard(GameTheme theme) {
    if (_controller.gameOver) {
      return _buildGameOverPanel(theme);
    }
    if (_controller.levelComplete) {
      return _buildWinPanel(theme);
    }

    final double boardSize = min(
      MediaQuery.of(context).size.width - 32,
      MediaQuery.of(context).size.height * 0.5,
    );

    return Container(
      width: boardSize,
      height: boardSize,
      color: Colors.transparent, // Completely transparent container
      child: GestureDetector(
        onTapUp: (details) {
          final RenderBox box = context.findRenderObject() as RenderBox;
          final localPos = box.globalToLocal(details.globalPosition);
          final cellX = (localPos.dx / (boardSize / _controller.cols)).floor();
          final cellY = (localPos.dy / (boardSize / _controller.rows)).floor();
          
          if (cellX >= 0 && cellX < _controller.cols && cellY >= 0 && cellY < _controller.rows) {
            _controller.tapCell(cellX, cellY);
          }
        },
        child: AnimatedBuilder(
          animation: ListNotifier([_shakeController, _flightController, _hintController]),
          builder: (context, _) {
            return CustomPaint(
              size: Size(boardSize, boardSize),
              painter: SnakeBoardPainter(
                snakes: _controller.snakes,
                rows: _controller.rows,
                cols: _controller.cols,
                theme: theme,
                animatingShakeSnake: _controller.animatingShakeSnake,
                animatingFlightSnake: _controller.animatingFlightSnake,
                shakeVal: _shakeController.value,
                flightVal: _flightController.value,
                hintPulse: _hintController.value,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGameOverPanel(GameTheme theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.gridBgColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.heart_broken_rounded, color: theme.accentColor, size: 64),
          const SizedBox(height: 16),
          Text(
            "OUT OF LIVES!",
            style: TextStyle(
              color: theme.textColor,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Don't worry, try again and clear the board!",
            style: TextStyle(color: theme.textColor.withOpacity(0.6), fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.arrowColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            onPressed: () {
              _controller.restartLevel();
            },
            child: const Text(
              "RETRY LEVEL",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinPanel(GameTheme theme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.gridBgColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars_rounded, color: Colors.amber, size: 64),
          const SizedBox(height: 16),
          Text(
            "LEVEL ${_controller.level} COMPLETE!",
            style: TextStyle(
              color: theme.textColor,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "You cleared the grid successfully!",
            style: TextStyle(color: theme.textColor.withOpacity(0.6), fontSize: 13),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.arrowColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            onPressed: () {
              _controller.nextLevel();
            },
            child: const Text(
              "NEXT LEVEL",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(GameTheme theme) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Text(
        "TAP THE ARROWS TO CLEAR THE WINDING LINES",
        style: TextStyle(
          color: theme.textColor.withOpacity(0.4),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  void _showSettingsDialog(GameTheme theme) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: theme.backgroundColor,
          title: Text(
            "Settings",
            style: TextStyle(color: theme.textColor, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.refresh_rounded, color: theme.textColor),
                title: Text("Restart Level", style: TextStyle(color: theme.textColor)),
                onTap: () {
                  Navigator.pop(context);
                  _controller.restartLevel();
                },
              ),
              ListTile(
                leading: Icon(Icons.help_outline_rounded, color: theme.textColor),
                title: Text("How to play", style: TextStyle(color: theme.textColor)),
                subtitle: Text(
                  "Tap any winding arrow line. If the path in front of the arrowhead is clear, the entire line will slide forward and fly off! Clear all lines to win.",
                  style: TextStyle(color: theme.textColor.withOpacity(0.6), fontSize: 11),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Close", style: TextStyle(color: theme.arrowColor)),
            ),
          ],
        );
      },
    );
  }
}

class SnakeBoardPainter extends CustomPainter {
  final List<SnakePath> snakes;
  final int rows;
  final int cols;
  final GameTheme theme;

  final SnakePath? animatingShakeSnake;
  final SnakePath? animatingFlightSnake;

  final double shakeVal;
  final double flightVal;
  final double hintPulse;

  SnakeBoardPainter({
    required this.snakes,
    required this.rows,
    required this.cols,
    required this.theme,
    required this.animatingShakeSnake,
    required this.animatingFlightSnake,
    required this.shakeVal,
    required this.flightVal,
    required this.hintPulse,
  });

  Offset _getDirectionVector(ArrowDirection dir) {
    switch (dir) {
      case ArrowDirection.up:
        return const Offset(0, -1);
      case ArrowDirection.down:
        return const Offset(0, 1);
      case ArrowDirection.left:
        return const Offset(-1, 0);
      case ArrowDirection.right:
        return const Offset(1, 0);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / cols;
    final cellHeight = size.height / rows;

    for (final snake in snakes) {
      final isShaking = snake.id == animatingShakeSnake?.id;
      final isFlying = snake.id == animatingFlightSnake?.id;

      // Determine animation offset vectors
      Offset animOffset = Offset.zero;
      double opacity = 1.0;

      if (isShaking) {
        final vector = _getDirectionVector(snake.direction);
        animOffset = vector * 10 * sin(shakeVal * 4 * pi) * (1.0 - shakeVal);
      } else if (isFlying) {
        final vector = _getDirectionVector(snake.direction);
        animOffset = vector * flightVal * size.width * 1.5;
        opacity = 1.0 - flightVal;
      }

      // Convert snake coordinates to Canvas centers
      final centers = snake.points.map((p) {
        final center = Offset((p.x + 0.5) * cellWidth, (p.y + 0.5) * cellHeight);
        return center + animOffset;
      }).toList();

      if (centers.isEmpty) continue;

      // Paint config for lines
      final linePaint = Paint()
        ..color = (snake.isHinted
            ? Colors.amber.withOpacity(0.5 + 0.5 * hintPulse)
            : theme.arrowColor).withOpacity(opacity)
        ..strokeWidth = 9.0
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final headPaint = Paint()
        ..color = (snake.isHinted
            ? Colors.amber
            : theme.arrowOutlineColor).withOpacity(opacity)
        ..style = PaintingStyle.fill;

      // Draw continuous winding line path
      final path = Path();
      path.moveTo(centers.first.dx, centers.first.dy);
      for (int i = 1; i < centers.length; i++) {
        path.lineTo(centers[i].dx, centers[i].dy);
      }
      canvas.drawPath(path, linePaint);

      // Draw solid sharp arrowhead terminating exactly at the head
      final headCenter = centers.last;
      final arrowSize = 8.5;
      final headPath = Path();

      switch (snake.direction) {
        case ArrowDirection.up:
          headPath.moveTo(headCenter.dx - arrowSize, headCenter.dy + arrowSize / 2);
          headPath.lineTo(headCenter.dx, headCenter.dy - arrowSize / 2);
          headPath.lineTo(headCenter.dx + arrowSize, headCenter.dy + arrowSize / 2);
          break;
        case ArrowDirection.down:
          headPath.moveTo(headCenter.dx - arrowSize, headCenter.dy - arrowSize / 2);
          headPath.lineTo(headCenter.dx, headCenter.dy + arrowSize / 2);
          headPath.lineTo(headCenter.dx + arrowSize, headCenter.dy - arrowSize / 2);
          break;
        case ArrowDirection.left:
          headPath.moveTo(headCenter.dx + arrowSize / 2, headCenter.dy - arrowSize);
          headPath.lineTo(headCenter.dx - arrowSize / 2, headCenter.dy);
          headPath.lineTo(headCenter.dx + arrowSize / 2, headCenter.dy + arrowSize);
          break;
        case ArrowDirection.right:
          headPath.moveTo(headCenter.dx - arrowSize / 2, headCenter.dy - arrowSize);
          headPath.lineTo(headCenter.dx + arrowSize / 2, headCenter.dy);
          headPath.lineTo(headCenter.dx - arrowSize / 2, headCenter.dy + arrowSize);
          break;
      }
      headPath.close();
      canvas.drawPath(headPath, headPaint);

      // If highlighted by AI solver, draw glowing halo around its center
      if (snake.isHinted) {
        final hintPaint = Paint()
          ..color = Colors.amber.withOpacity(0.18 * hintPulse)
          ..style = PaintingStyle.fill;
        // Draw halo on its middle segment
        final middleIndex = centers.length ~/ 2;
        canvas.drawCircle(centers[middleIndex], 16.0, hintPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant SnakeBoardPainter oldDelegate) => true;
}

/// Helper bundle notifier
class ListNotifier extends ChangeNotifier {
  ListNotifier(List<Listenable> listenables) {
    for (final listenable in listenables) {
      listenable.addListener(notifyListeners);
    }
  }
}
