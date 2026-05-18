import 'dart:async';
import 'package:flutter/material.dart';
import '../providers/custom_provider.dart';
import '../providers/game_state.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Timer(const Duration(milliseconds: 2500), () {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const HomeScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 600),
        ),
      );
    });
  }

  @override
  void dispose() {
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<GameStateProvider>(context);
    final bgColor = state.isDarkMode ? const Color(0xff121212) : const Color(0xffF5EBDD);
    final primaryColor = state.isDarkMode ? const Color(0xffdfcca1) : const Color(0xff6B4F3A);

    return Scaffold(
      backgroundColor: bgColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Rotating minimalist arrow maze logo
            RotationTransition(
              turns: _rotateController,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  border: Border.all(color: primaryColor, width: 4.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Icon(
                    Icons.navigation_rounded,
                    color: primaryColor,
                    size: 42,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              "ARROW MAZE",
              style: TextStyle(
                color: primaryColor,
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: 3.0,
                fontFamily: 'serif',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Follow the directed pathways",
              style: TextStyle(
                color: primaryColor.withOpacity(0.55),
                fontSize: 12,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
