import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/models.dart';

class BotEWidget extends StatelessWidget {
  final BotMood mood;
  final double scale;

  const BotEWidget({super.key, required this.mood, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    final data = botMoods[mood]!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: EdgeInsets.symmetric(horizontal: 20 * scale, vertical: 16 * scale),
      decoration: BoxDecoration(
        color: data.color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20 * scale),
        border: Border.all(color: data.color.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(color: data.color.withOpacity(0.15), blurRadius: 24, spreadRadius: 0)],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 400),
          style: GoogleFonts.dmMono(
            fontSize: 30 * scale,
            color: data.color,
            shadows: [Shadow(color: data.color.withOpacity(0.6), blurRadius: 20)],
          ),
          child: Text(data.face).animate(key: ValueKey(mood)).fadeIn(duration: 300.ms),
        ),
        SizedBox(height: 6 * scale),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 400),
          style: GoogleFonts.dmMono(
            fontSize: 9 * scale,
            color: data.color.withOpacity(0.85),
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
          child: Text(data.label),
        ),
      ]),
    );
  }
}