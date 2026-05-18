import 'dart:math';
import 'package:flutter/material.dart';
import '../providers/custom_provider.dart';
import '../providers/game_state.dart';
import 'level_select_screen.dart';
import 'game_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late AnimationController _driftController;

  @override
  void initState() {
    super.initState();
    _driftController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 25),
    )..repeat();
  }

  @override
  void dispose() {
    _driftController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<GameStateProvider>(context);
    final isDark = state.isDarkMode;

    final bgColor = isDark ? const Color(0xff121212) : const Color(0xffF5EBDD);
    final primaryColor = isDark ? const Color(0xffdfcca1) : const Color(0xff6B4F3A);
    final accentColor = isDark ? const Color(0xff00f2fe) : const Color(0xff6B4F3A);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Drifting artistic labyrinth background
          AnimatedBuilder(
            animation: _driftController,
            builder: (context, _) {
              return CustomPaint(
                size: Size.infinite,
                painter: DriftingBackgroundPainter(
                  progress: _driftController.value,
                  isDark: isDark,
                ),
              );
            },
          ),

          // Main Menu UI overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  // Top Stats Area
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Best score
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: primaryColor.withOpacity(0.1), width: 1),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 20),
                            const SizedBox(width: 6),
                            Text(
                              "BEST: ${state.bestScore}",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Coins display
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: primaryColor.withOpacity(0.1), width: 1),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.circle, color: Colors.amber, size: 14),
                            const SizedBox(width: 6),
                            Text(
                              "${state.totalCoins}",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // Game Title Banner
                  Text(
                    "ARROW MAZE",
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                      fontFamily: 'serif',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 2,
                    width: 120,
                    color: primaryColor.withOpacity(0.2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "AN OFF-LINE PUZZLE ODYSSEY",
                    style: TextStyle(
                      color: primaryColor.withOpacity(0.45),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),

                  const Spacer(flex: 3),

                  // Menu Action Buttons (Premium modern flat blocks with soft shadows)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Direct PLAY Button
                      _buildMenuButton(
                        label: "NEW GAME",
                        icon: Icons.play_arrow_rounded,
                        color: primaryColor,
                        textColor: isDark ? const Color(0xff121212) : const Color(0xffF5EBDD),
                        onTap: () {
                          state.selectLevel(1); // Start at level 1
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const GameScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Continue Button (Takes you to unlockedLevel)
                      _buildMenuButton(
                        label: "CONTINUE  (Lvl ${state.unlockedLevel})",
                        icon: Icons.fast_forward_rounded,
                        color: primaryColor.withOpacity(0.08),
                        textColor: primaryColor,
                        onTap: () {
                          state.selectLevel(state.unlockedLevel);
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const GameScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Level select Grid
                      _buildMenuButton(
                        label: "LEVEL SELECT",
                        icon: Icons.grid_view_rounded,
                        color: primaryColor.withOpacity(0.08),
                        textColor: primaryColor,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const LevelSelectScreen()),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // Settings Screen
                      _buildMenuButton(
                        label: "SETTINGS",
                        icon: Icons.settings_rounded,
                        color: primaryColor.withOpacity(0.08),
                        textColor: primaryColor,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (context) => const SettingsScreen()),
                          );
                        },
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // Footer credits
                  Text(
                    "AND SAYEM • 2026",
                    style: TextStyle(
                      color: primaryColor.withOpacity(0.25),
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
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

  Widget _buildMenuButton({
    required String label,
    required IconData icon,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: textColor, size: 22),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DriftingBackgroundPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  DriftingBackgroundPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark ? const Color(0xffdfcca1).withOpacity(0.02) : const Color(0xff6B4F3A).withOpacity(0.03)
      ..strokeWidth = 1.5;

    // Drifting coordinates offset calculations
    final angle = progress * 2 * pi;
    final offsetX = cos(angle) * 45.0;
    final offsetY = sin(angle) * 45.0;

    const spacing = 40.0;
    final cols = (size.width / spacing).ceil() + 4;
    final rows = (size.height / spacing).ceil() + 4;

    for (int y = -2; y < rows; y++) {
      for (int x = -2; x < cols; x++) {
        final startX = x * spacing + offsetX;
        final startY = y * spacing + offsetY;

        // Draw an artistic vector grid representing coordinates of a labyrinth
        canvas.drawLine(Offset(startX, startY), Offset(startX + spacing, startY), paint);
        canvas.drawLine(Offset(startX, startY), Offset(startX, startY + spacing), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
