import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/theme.dart';
import 'auth_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _barController;
  late Animation<double> _barProgress;

  @override
  void initState() {
    super.initState();

    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _barProgress = CurvedAnimation(
      parent: _barController,
      curve: Curves.easeInOut,
    );

    // Start loading bar after a short delay
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _barController.forward();
    });

    // Navigate to auth after splash completes
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const AuthScreen(),
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _barController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),

            // Logo mark
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kAccentYellow, kAccentOrange],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: kAccentYellow.withOpacity(0.3),
                    blurRadius: 40,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: const Center(
                child: Text('✦', style: TextStyle(fontSize: 36, color: Colors.black)),
              ),
            )
                .animate()
                .scale(begin: const Offset(0.6, 0.6), duration: 600.ms, curve: Curves.easeOutBack)
                .fadeIn(duration: 500.ms),

            const SizedBox(height: 24),

            // App name
            Text(
              'QUESTIFY',
              style: GoogleFonts.dmMono(
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: Colors.white.withOpacity(0.92),
                letterSpacing: 6,
              ),
            )
                .animate(delay: 300.ms)
                .fadeIn(duration: 500.ms)
                .slideY(begin: 0.2, end: 0),

            const SizedBox(height: 10),

            // Tagline
            Text(
              'Study smarter. Focus deeper.',
              style: GoogleFonts.dmSans(
                fontSize: 15,
                color: Colors.white.withOpacity(0.35),
                letterSpacing: 0.5,
              ),
            )
                .animate(delay: 500.ms)
                .fadeIn(duration: 500.ms)
                .slideY(begin: 0.2, end: 0),

            const Spacer(flex: 2),

            // Loading bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _barProgress,
                    builder: (_, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _barProgress.value,
                        minHeight: 3,
                        backgroundColor: Colors.white.withOpacity(0.08),
                        valueColor: const AlwaysStoppedAnimation<Color>(kAccentYellow),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Preparing your study space...',
                    style: GoogleFonts.dmSans(
                      fontSize: 11,
                      color: Colors.white.withOpacity(0.2),
                      letterSpacing: 0.5,
                    ),
                  ).animate(delay: 600.ms).fadeIn(duration: 400.ms),
                ],
              ),
            ).animate(delay: 600.ms).fadeIn(duration: 400.ms),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}