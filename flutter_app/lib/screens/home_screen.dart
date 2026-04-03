import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/models.dart';
import '../models/theme.dart';
import '../models/app_settings.dart';
import '../services/auth_service.dart';
import '../widgets/subject_card.dart';
import '../widgets/bot_e_widget.dart';
import '../widgets/pomodoro_timer.dart';
import 'study_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppSettingsData settings;
  final ValueChanged<AppSettingsData> onSettingsChanged;
  final VoidCallback? onViewRewards;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    this.onViewRewards,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  BotMood _botMood = BotMood.idle;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final name = user?.displayName ?? 'Learner';

    return Scaffold(
      backgroundColor: kBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [

            // ── Greeting — centred ────────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '$_greeting, $name',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.38),
                  ),
                ),
                const SizedBox(height: 8),
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(children: [
                    TextSpan(
                      text: 'What are we ',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withOpacity(0.92),
                        height: 1.15,
                      ),
                    ),
                    TextSpan(
                      text: 'learning today?',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: kAccentPurpleLight,
                        height: 1.15,
                      ),
                    ),
                  ]),
                ),
              ],
            ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),

            const SizedBox(height: 32),

            // ── Focus Panel — Bot-E + Pomodoro ────────────────────────────
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.02),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: kBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BotEWidget(mood: _botMood, scale: 1.4),
                      const SizedBox(height: 8),
                      Text(
                        'BOT-E',
                        style: GoogleFonts.dmMono(
                          fontSize: 9,
                          letterSpacing: 2,
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    width: 1,
                    height: 160,
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    color: Colors.white.withOpacity(0.07),
                  ),
                  Expanded(
                    child: PomodoroTimer(
                      onMoodChange: (m) => setState(() => _botMood = m),
                    ),
                  ),
                ],
              ),
            ).animate(delay: 80.ms).fadeIn().slideY(begin: 0.06, end: 0),

            const SizedBox(height: 36),

            // ── Subjects label ────────────────────────────────────────────
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'SUBJECTS',
                style: GoogleFonts.dmMono(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.28),
                  letterSpacing: 2.5,
                ),
              ).animate(delay: 160.ms).fadeIn(),
            ),

            const SizedBox(height: 14),

            // ── Subject grid ──────────────────────────────────────────────
            LayoutBuilder(builder: (context, constraints) {
              final cols = constraints.maxWidth > 600 ? 3 : 2;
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
                        pageBuilder: (_, __, ___) => StudyScreen(
                          subject: e.value,
                          onViewRewards: () {
                            Navigator.of(context).pop();
                            widget.onViewRewards?.call();
                          },
                        ),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                        transitionDuration: const Duration(milliseconds: 300),
                      ),
                    ),
                  );
                }).toList(),
              );
            }).animate(delay: 200.ms).fadeIn(),
          ],
        ),
      ),
    );
  }
}