import 'package:flutter/material.dart';
import '../models/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/models.dart';

class SubjectCard extends StatefulWidget {
  final Subject subject;
  final int index;
  final VoidCallback onTap;

  const SubjectCard({super.key, required this.subject, required this.index, required this.onTap});

  @override
  State<SubjectCard> createState() => _SubjectCardState();
}

class _SubjectCardState extends State<SubjectCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.subject;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
          decoration: BoxDecoration(
            color: _hovered ? s.bg : Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hovered ? s.color.withOpacity(0.4) : Colors.white.withOpacity(0.07),
              width: 1.5,
            ),
            boxShadow: _hovered
                ? [BoxShadow(color: s.color.withOpacity(0.18), blurRadius: 36, offset: const Offset(0, 12))]
                : [],
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Subject abbreviation badge
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: s.color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: s.color.withOpacity(0.25), width: 1),
                    ),
                    child: Center(
                      child: Text(
                        s.icon,
                        style: GoogleFonts.dmMono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: s.color,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Big centered title
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 250),
                    style: GoogleFonts.playfairDisplay(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: _hovered ? s.color : Colors.white.withOpacity(0.88),
                    ),
                    child: Text(s.name, textAlign: TextAlign.center),
                  ),
                  const SizedBox(height: 12),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: _hovered ? 38 : 24,
                    height: 3,
                    decoration: BoxDecoration(
                      color: _hovered ? s.color : Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    )
        .animate(delay: (widget.index * 70).ms)
        .fadeIn(duration: 400.ms)
        .slideY(begin: 0.12, end: 0, duration: 400.ms, curve: Curves.easeOut);
  }
}