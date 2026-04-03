import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/theme.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/streak_heatmap.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _firestore = FirestoreService();
  Map<String, dynamic> _stats       = {};
  Map<DateTime, int>   _activity    = {};
  bool                 _loading     = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats    = await _firestore.getStats();
      final activity = await _firestore.getActivityData();
      if (mounted) {
        setState(() {
          _stats    = stats;
          _activity = activity;
          _loading  = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatMinutes(int mins) {
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final user    = AuthService().currentUser;
    final name    = user?.displayName ?? 'Learner';
    final email   = user?.email ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'Q';

    final sessions  = _stats['totalSessions']     ?? 0;
    final focusMins = _stats['totalFocusMinutes'] ?? 0;
    final quizAvg   = (_stats['quizAverage']      ?? 0.0) as num;
    final curStreak = _stats['currentStreak']     ?? 0;
    final lonStreak = _stats['longestStreak']     ?? 0;

    return Scaffold(
      backgroundColor: kBackground,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: kAccentPurple))
          : RefreshIndicator(
              onRefresh: _load,
              color: kAccentPurple,
              backgroundColor: kSurface,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(48, 48, 48, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Title ───────────────────────────────────────────
                    Text('Profile',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withOpacity(0.92),
                        )).animate().fadeIn(duration: 400.ms),

                    const SizedBox(height: 40),

                    // ── Avatar + info ────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: kBorder),
                      ),
                      child: Row(children: [
                        Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [kAccentPurple, Color(0xFF4C1D95)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(initial,
                                style: GoogleFonts.playfairDisplay(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name,
                                  style: GoogleFonts.playfairDisplay(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withOpacity(0.9))),
                              const SizedBox(height: 4),
                              Text(email,
                                  style: GoogleFonts.dmSans(
                                      fontSize: 13,
                                      color: Colors.white.withOpacity(0.32))),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kAccentPurple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: kAccentPurple.withOpacity(0.2)),
                                ),
                                child: Text('Pro Learner',
                                    style: GoogleFonts.dmSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: kAccentPurpleLight)),
                              ),
                            ],
                          ),
                        ),
                      ]),
                    ).animate(delay: 100.ms).fadeIn().slideY(begin: 0.08, end: 0),

                    const SizedBox(height: 20),

                    // ── Real stats ───────────────────────────────────────
                    Row(children: [
                      _StatCard(
                          value: '$sessions',
                          label: 'Sessions'),
                      const SizedBox(width: 12),
                      _StatCard(
                          value: _formatMinutes(focusMins as int),
                          label: 'Focus Time'),
                      const SizedBox(width: 12),
                      _StatCard(
                          value: '${quizAvg.toStringAsFixed(0)}%',
                          label: 'Quiz Avg'),
                    ]).animate(delay: 160.ms).fadeIn(),

                    const SizedBox(height: 20),

                    // ── Streak heatmap with real data ────────────────────
                    StreakHeatmap(
                      activityData:  _activity,
                      currentStreak: curStreak,
                      longestStreak: lonStreak,
                    ).animate(delay: 220.ms).fadeIn().slideY(begin: 0.08, end: 0),

                    const SizedBox(height: 20),

                    // ── XP summary ───────────────────────────────────────
                    _SectionCard(
                      title: 'Study Progress',
                      child: Row(children: [
                        Expanded(child: _ProgressItem(
                          label: 'Total XP',
                          value: '${_stats['totalXp'] ?? 0}',
                        )),
                        Expanded(child: _ProgressItem(
                          label: 'Level',
                          value: '${_stats['level'] ?? 1}',
                        )),
                        Expanded(child: _ProgressItem(
                          label: 'Best Streak',
                          value: '${lonStreak}d',
                        )),
                      ]),
                    ).animate(delay: 280.ms).fadeIn(),

                  ],
                ),
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value, label;
  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Column(children: [
          Text(value,
              style: GoogleFonts.dmMono(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: kAccentPurpleLight)),
          const SizedBox(height: 4),
          Text(label,
              style: GoogleFonts.dmSans(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.3),
                  letterSpacing: 0.5)),
        ]),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: GoogleFonts.playfairDisplay(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.85))),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }
}

class _ProgressItem extends StatelessWidget {
  final String label, value;
  const _ProgressItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value,
          style: GoogleFonts.dmMono(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: kAccentPurpleLight)),
      const SizedBox(height: 4),
      Text(label,
          style: GoogleFonts.dmSans(
              fontSize: 11,
              color: Colors.white.withOpacity(0.3))),
    ]);
  }
}