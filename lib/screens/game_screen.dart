import 'dart:math';
import 'package:flutter/material.dart';
import '../providers/custom_provider.dart';
import '../providers/game_state.dart';
import '../models/maze_cell.dart';
import '../widgets/maze_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late AnimationController _hintPulseController;
  late AnimationController _errorShakeController;
  late AnimationController _wallWobbleController;
  
  Offset? _dragStart;
  final List<Offset> _dragPoints = [];

  @override
  void initState() {
    super.initState();
    // Initialize the level immediately
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<GameStateProvider>(context, listen: false).initLevel();
    });

    _hintPulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _errorShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _wallWobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _hintPulseController.dispose();
    _errorShakeController.dispose();
    _wallWobbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<GameStateProvider>(context);
    final theme = state.isDarkMode;

    final bgColor = theme ? const Color(0xff121212) : const Color(0xffF5EBDD);
    final primaryColor = theme ? const Color(0xffdfcca1) : const Color(0xff6B4F3A);

    // Watch for wrong movement — trigger wall wobble animation
    if (state.wrongMoveTriggered && !_wallWobbleController.isAnimating) {
      _wallWobbleController.forward(from: 0.0).then((_) => _wallWobbleController.reverse());
    }

    // Auto-trigger Win / Game Over overlays
    if (state.isLevelCompleted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWinDialog(context, state, primaryColor));
    } else if (state.isGameOver) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showGameOverDialog(context, state, primaryColor));
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopHUD(state, primaryColor),
            _buildMetricsHUD(state, primaryColor),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildMazeBoard(state, primaryColor, bgColor, theme),
                ),
              ),
            ),
            _buildBottomControls(state, primaryColor, bgColor, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHUD(GameStateProvider state, Color primaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: primaryColor, size: 20),
            onPressed: () {
              state.pauseGame();
              _showPauseDialog(context, state, primaryColor);
            },
          ),
          
          Text(
            "LEVEL ${state.currentLevel}",
            style: TextStyle(
              color: primaryColor,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              fontFamily: 'serif',
            ),
          ),

          // Coins Display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: primaryColor.withOpacity(0.1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.circle, color: Colors.amber, size: 12),
                const SizedBox(width: 4),
                Text(
                  "${state.totalCoins}",
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsHUD(GameStateProvider state, Color primaryColor) {
    if (state.currentLevelConfig == null) return const SizedBox.shrink();
    final config = state.currentLevelConfig!;

    // Timer layout
    final minutes = (state.secondsElapsed ~/ 60).toString().padLeft(2, '0');
    final seconds = (state.secondsElapsed % 60).toString().padLeft(2, '0');
    final timeStr = "$minutes:$seconds";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Timer
          _buildHUDMetric(
            icon: Icons.timer_outlined,
            label: timeStr,
            subLabel: "Limit: ${(config.timeLimitSeconds ~/ 60)}m",
            primaryColor: primaryColor,
          ),

          // Target moves
          _buildHUDMetric(
            icon: Icons.navigation_outlined,
            label: "${state.movesCount}",
            subLabel: "Target: ${config.targetMoves}",
            primaryColor: primaryColor,
          ),

          // Difficulty Label
          _buildHUDMetric(
            icon: Icons.dashboard_outlined,
            label: config.difficulty,
            subLabel: "${config.cols}x${config.rows} Grid",
            primaryColor: primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildHUDMetric({
    required IconData icon,
    required String label,
    required String subLabel,
    required Color primaryColor,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: primaryColor.withOpacity(0.6), size: 16),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w900,
                fontSize: 14,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          subLabel,
          style: TextStyle(
            color: primaryColor.withOpacity(0.4),
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildMazeBoard(GameStateProvider state, Color primaryColor, Color bgColor, bool theme) {
    if (state.grid.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    final double boardSize = min(
      MediaQuery.of(context).size.width - 32,
      MediaQuery.of(context).size.height * 0.52,
    );

    return AnimatedBuilder(
      animation: ListNotifier([_wallWobbleController, _hintPulseController]),
      builder: (context, _) {
        return Container(
          width: boardSize,
          height: boardSize,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: primaryColor.withOpacity(0.05), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: theme ? Colors.black.withOpacity(0.5) : const Color(0xffd1c0a8).withOpacity(0.7),
                blurRadius: 16,
                offset: const Offset(8, 8),
              ),
              BoxShadow(
                color: theme ? const Color(0xff2a2a2a) : Colors.white,
                blurRadius: 16,
                offset: const Offset(-8, -8),
              ),
            ],
          ),
          child: GestureDetector(
            onPanStart: (details) {
              _dragStart = details.localPosition;
              setState(() {
                _dragPoints.clear();
                _dragPoints.add(details.localPosition);
              });
            },
            onPanUpdate: (details) {
              if (_dragStart == null) return;

              // Always record drag points for wavy trail rendering
              setState(() {
                _dragPoints.add(details.localPosition);
                // Keep trail manageable — only last 40 points
                if (_dragPoints.length > 40) _dragPoints.removeAt(0);
              });

              final dx = details.localPosition.dx - _dragStart!.dx;
              final dy = details.localPosition.dy - _dragStart!.dy;

              const threshold = 24.0;

              if (dx.abs() > threshold || dy.abs() > threshold) {
                if (dx.abs() > dy.abs()) {
                  if (dx > 0) {
                    state.movePlayer(MazeDirection.right);
                  } else {
                    state.movePlayer(MazeDirection.left);
                  }
                } else {
                  if (dy > 0) {
                    state.movePlayer(MazeDirection.down);
                  } else {
                    state.movePlayer(MazeDirection.up);
                  }
                }
                _dragStart = details.localPosition;
              }
            },
            onPanEnd: (_) {
              // Clear wavy trail when finger is lifted
              setState(() {
                _dragPoints.clear();
                _dragStart = null;
              });
            },
            child: CustomPaint(
              size: Size(boardSize, boardSize),
              painter: MazePainter(
                grid: state.grid,
                rows: state.currentLevelConfig!.rows,
                cols: state.currentLevelConfig!.cols,
                playerX: state.playerX,
                playerY: state.playerY,
                travelTrail: state.travelTrail,
                solutionPath: state.solutionPath,
                isHintActive: state.isHintActive,
                isDarkMode: state.isDarkMode,
                pulseVal: _hintPulseController.value,
                isErrorRed: state.wrongMoveTriggered,
                dragPoints: _dragPoints,
                hitWallX: state.hitWallX,
                hitWallY: state.hitWallY,
                hitWallDirection: state.hitWallDirection,
                wallWobble: _wallWobbleController.value,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls(GameStateProvider state, Color primaryColor, Color bgColor, bool theme) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Restart Level
          _buildActionButton(
            icon: Icons.refresh_rounded,
            label: "Restart",
            primaryColor: primaryColor,
            bgColor: bgColor,
            theme: theme,
            onTap: () => state.restartLevel(),
          ),

          // Solver Hint Path (only for Level 1)
          if (state.currentLevel == 1)
            _buildActionButton(
              icon: Icons.lightbulb_outline_rounded,
              label: "Hint",
              primaryColor: Colors.amber,
              bgColor: bgColor,
              theme: theme,
              onTap: () => state.showHint(),
              hasBadge: true,
            ),

          // Pause
          _buildActionButton(
            icon: Icons.pause_rounded,
            label: "Pause",
            primaryColor: primaryColor,
            bgColor: bgColor,
            theme: theme,
            onTap: () {
              state.pauseGame();
              _showPauseDialog(context, state, primaryColor);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color primaryColor,
    required Color bgColor,
    required bool theme,
    required VoidCallback onTap,
    bool hasBadge = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
              border: Border.all(
                color: primaryColor.withOpacity(0.05),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme ? Colors.black.withOpacity(0.5) : const Color(0xffd1c0a8).withOpacity(0.7),
                  blurRadius: 10,
                  offset: const Offset(4, 4),
                ),
                BoxShadow(
                  color: theme ? const Color(0xff2a2a2a) : Colors.white,
                  blurRadius: 10,
                  offset: const Offset(-4, -4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                Icon(icon, color: primaryColor, size: 24),
                if (hasBadge)
                  Container(
                    padding: const EdgeInsets.all(2.0),
                    decoration: const BoxDecoration(
                      color: Colors.amber,
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      'AD',
                      style: TextStyle(color: Colors.white, fontSize: 6, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              color: primaryColor.withOpacity(0.8),
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  void _showPauseDialog(BuildContext context, GameStateProvider state, Color primaryColor) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            backgroundColor: state.isDarkMode ? const Color(0xff1d1d1d) : const Color(0xffF5EBDD),
            title: Text(
              "GAME PAUSED",
              style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontFamily: 'serif', letterSpacing: 1.0),
              textAlign: TextAlign.center,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.play_arrow_rounded, color: primaryColor),
                  title: Text("Resume", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                  onTap: () {
                    state.resumeGame();
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.refresh_rounded, color: primaryColor),
                  title: Text("Restart", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                  onTap: () {
                    state.restartLevel();
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.home_outlined, color: primaryColor),
                  title: Text("Home Menu", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(context); // Close dialog
                    Navigator.pop(context); // Close GameScreen back to Home
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWinDialog(BuildContext context, GameStateProvider state, Color primaryColor) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            backgroundColor: state.isDarkMode ? const Color(0xff1d1d1d) : const Color(0xffF5EBDD),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Column(
              children: [
                const Icon(Icons.stars_rounded, color: Colors.amber, size: 54),
                const SizedBox(height: 12),
                Text(
                  "LEVEL COMPLETED!",
                  style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontFamily: 'serif'),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Score: ${state.currentScore}",
                  style: TextStyle(color: primaryColor, fontSize: 18, fontWeight: FontWeight.w900, fontFamily: 'monospace'),
                ),
                const SizedBox(height: 12),
                Text(
                  "Moves: ${state.movesCount} (Target: ${state.currentLevelConfig?.targetMoves})",
                  style: TextStyle(color: primaryColor.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  "Time: ${state.secondsElapsed}s",
                  style: TextStyle(color: primaryColor.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.circle, color: Colors.amber, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        "+${state.currentLevelConfig?.coinReward} Coins Claimed!",
                        style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                onPressed: () {
                  Navigator.pop(context); // Close Win modal
                  if (state.currentLevel < 100) {
                    state.selectLevel(state.currentLevel + 1);
                  } else {
                    Navigator.pop(context); // Exit back to select
                  }
                },
                child: const Text(
                  "CONTINUE",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showGameOverDialog(BuildContext context, GameStateProvider state, Color primaryColor) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            backgroundColor: state.isDarkMode ? const Color(0xff1d1d1d) : const Color(0xffF5EBDD),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Column(
              children: [
                Icon(Icons.hourglass_bottom_rounded, color: primaryColor, size: 54),
                const SizedBox(height: 12),
                Text(
                  "TIME OUT!",
                  style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontFamily: 'serif'),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            content: Text(
              "You ran out of time. Don't worry, try again and beat the maze!",
              style: TextStyle(color: primaryColor.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                onPressed: () {
                  Navigator.pop(context); // Close modal
                  state.restartLevel();
                },
                child: const Text(
                  "RETRY LEVEL",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ListNotifier extends ChangeNotifier {
  ListNotifier(List<Listenable> listenables) {
    for (final listenable in listenables) {
      listenable.addListener(notifyListeners);
    }
  }
}
