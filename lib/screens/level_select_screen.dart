import 'package:flutter/material.dart';
import '../providers/custom_provider.dart';
import '../providers/game_state.dart';
import 'game_screen.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key});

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
            // Header Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: primaryColor.withOpacity(0.8),
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Text(
                    "LEVEL SELECT",
                    style: TextStyle(
                      color: primaryColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      fontFamily: 'serif',
                    ),
                  ),
                  // Coins status badge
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
            ),

            const SizedBox(height: 8),

            // 100+ Levels grid selection nodes
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: 100,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.0,
                  ),
                  itemBuilder: (context, index) {
                    final lvl = index + 1;
                    final isUnlocked = lvl <= state.unlockedLevel;

                    return _buildLevelNode(context, lvl, isUnlocked, primaryColor, isDark, state);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelNode(
    BuildContext context,
    int lvl,
    bool isUnlocked,
    Color primaryColor,
    bool isDark,
    GameStateProvider state,
  ) {
    if (!isUnlocked) {
      // Locked node
      return Container(
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: primaryColor.withOpacity(0.08),
            width: 1.2,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.lock_outline_rounded,
            color: primaryColor.withOpacity(0.25),
            size: 22,
          ),
        ),
      );
    }

    // Unlocked Node (Premium flat clickable cards)
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff1d1d1d) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: primaryColor.withOpacity(0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            state.selectLevel(lvl);
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const GameScreen()),
            );
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "$lvl",
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(height: 4),
              // Stars progress display (3 small dots/stars)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (starIdx) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Icon(
                      Icons.star_rounded,
                      color: Colors.amber.withOpacity(0.85),
                      size: 9,
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
