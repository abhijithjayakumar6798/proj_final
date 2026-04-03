import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/models.dart';
import '../models/theme.dart';
import '../widgets/subject_card.dart';
import 'study_screen.dart';

class TestYourselfScreen extends StatefulWidget {
  const TestYourselfScreen({super.key});

  @override
  State<TestYourselfScreen> createState() => _TestYourselfScreenState();
}

class _TestYourselfScreenState extends State<TestYourselfScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(48, 48, 48, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ── Title ─────────────────────────────────────────────────
                Text(
                  'Test Yourself',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ).animate().fadeIn(duration: 400.ms),

                const SizedBox(height: 8),

                Text(
                  'Pick a subject and challenge your knowledge.',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.32),
                  ),
                ).animate(delay: 100.ms).fadeIn(),

                const SizedBox(height: 40),

                // ── Subject grid ──────────────────────────────────────────
                LayoutBuilder(builder: (context, constraints) {
                  final cols = constraints.maxWidth > 900 ? 4
                      : constraints.maxWidth > 600 ? 3 : 2;
                  return GridView.count(
                    crossAxisCount: cols,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 0.95,
                    children: subjects.asMap().entries.map((e) {
                      return SubjectCard(
                        subject: e.value,
                        index: e.key,
                        onTap: () => Navigator.of(context).push(
                          PageRouteBuilder(
                            pageBuilder: (_, __, ___) =>
                                StudyScreen(subject: e.value, startOnQuiz: true),
                            transitionsBuilder: (_, anim, __, child) =>
                                FadeTransition(opacity: anim, child: child),
                            transitionDuration: const Duration(milliseconds: 300),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                }).animate(delay: 160.ms).fadeIn(),

                const SizedBox(height: 40),

                // ── Info card ─────────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: kAccentPurple.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kAccentPurple.withOpacity(0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How it works',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(
                        step: '1',
                        text: 'Select a subject above.',
                      ),
                      _InfoRow(
                        step: '2',
                        text: 'Upload your study material in the Materials tab if you have not already.',
                      ),
                      _InfoRow(
                        step: '3',
                        text: 'A 5-question multiple choice quiz will be generated from your documents.',
                      ),
                      _InfoRow(
                        step: '4',
                        text: 'Each correct answer earns XP. Wrong answers show an explanation.',
                      ),
                    ],
                  ),
                ).animate(delay: 240.ms).fadeIn(),

              ],
            ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String step, text;
  const _InfoRow({required this.step, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22, height: 22,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: kAccentPurple.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: kAccentPurple.withOpacity(0.3)),
            ),
            child: Center(
              child: Text(step,
                  style: GoogleFonts.dmMono(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: kAccentPurpleLight)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: GoogleFonts.dmSans(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.5),
                    height: 1.5)),
          ),
        ],
      ),
    );
  }
}