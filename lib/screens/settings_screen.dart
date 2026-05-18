import 'package:flutter/material.dart';
import '../providers/custom_provider.dart';
import '../providers/game_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<GameStateProvider>(context);
    final isDark = state.isDarkMode;

    final bgColor = isDark ? const Color(0xff121212) : const Color(0xffF5EBDD);
    final primaryColor = isDark ? const Color(0xffdfcca1) : const Color(0xff6B4F3A);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: primaryColor.withOpacity(0.8),
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "SETTINGS",
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      fontFamily: 'serif',
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Settings List
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // Sound Effects Toggle
                  _buildSettingCard(
                    title: "Sound Effects",
                    subtitle: "Toggle game sound effects",
                    icon: state.isSoundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    primaryColor: primaryColor,
                    isDark: isDark,
                    trailing: Switch(
                      activeColor: primaryColor,
                      value: state.isSoundEnabled,
                      onChanged: (val) => state.toggleSound(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Dark Mode Toggle
                  _buildSettingCard(
                    title: "Dark Mode",
                    subtitle: "Toggle gorgeous dark ambient grids",
                    icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    primaryColor: primaryColor,
                    isDark: isDark,
                    trailing: Switch(
                      activeColor: primaryColor,
                      value: isDark,
                      onChanged: (val) => state.toggleTheme(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Reset Stats Prompt
                  _buildSettingCard(
                    title: "Reset Progress",
                    subtitle: "Clear all unlocked levels and high scores",
                    icon: Icons.restore_rounded,
                    primaryColor: Colors.redAccent,
                    isDark: isDark,
                    onTap: () => _showResetDialog(context, state, primaryColor),
                    trailing: Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: primaryColor.withOpacity(0.4),
                      size: 16,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Labyrinth Directed Guide Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: primaryColor.withOpacity(0.08)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.help_outline_rounded, color: primaryColor, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              "HOW TO PLAY",
                              style: TextStyle(
                                color: primaryColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildGuideStep(
                          stepNumber: "1",
                          description: "Follow Directed Chevrons: You can swipe anywhere, but your movement direction must match the exact arrow inside your player's active cell.",
                          primaryColor: primaryColor,
                        ),
                        const SizedBox(height: 12),
                        _buildGuideStep(
                          stepNumber: "2",
                          description: "Shortest Pathway Wins: Reach the red exit flag in the fewest possible moves to earn a maximum of 3 Stars and Coin rewards.",
                          primaryColor: primaryColor,
                        ),
                        const SizedBox(height: 12),
                        _buildGuideStep(
                          stepNumber: "3",
                          description: "Unlock Solvable Levels: Each level increases size dynamically (Easy 10x10, Medium 15x15, Hard 20x20) and is mathematically guaranteed 100% solvable.",
                          primaryColor: primaryColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color primaryColor,
    required bool isDark,
    required Widget trailing,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff1d1d1d) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Icon(icon, color: primaryColor),
        title: Text(
          title,
          style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: primaryColor.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.bold),
        ),
        trailing: trailing,
        onTap: onTap,
      ),
    );
  }

  Widget _buildGuideStep({
    required String stepNumber,
    required String description,
    required Color primaryColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            stepNumber,
            style: TextStyle(
              color: primaryColor,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              fontFamily: 'monospace',
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            description,
            style: TextStyle(
              color: primaryColor.withOpacity(0.7),
              fontSize: 12,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  void _showResetDialog(BuildContext context, GameStateProvider state, Color primaryColor) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: state.isDarkMode ? const Color(0xff1d1d1d) : const Color(0xffF5EBDD),
          title: Text(
            "RESET GAME PROGRESS?",
            style: TextStyle(color: primaryColor, fontWeight: FontWeight.w900, fontFamily: 'serif'),
          ),
          content: Text(
            "This will delete all unlocked levels, scores, and rewards forever. This action is irreversible.",
            style: TextStyle(color: primaryColor.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("CANCEL", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                state.resetAllProgress();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: primaryColor,
                    content: const Text(
                      "Progress reset successfully!",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
              child: const Text("RESET ALL", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900)),
            ),
          ],
        );
      },
    );
  }
}
