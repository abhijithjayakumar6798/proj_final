import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/theme.dart';
import '../services/reward_state.dart';
import '../services/firestore_service.dart';

// ── Badge definitions ─────────────────────────────────────────────────────────

class Badge {
  final String id;
  final String title;
  final String description;
  final String icon;
  final BadgeType type;

  const Badge({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.type,
  });
}

enum BadgeType { streak, questions, level, quiz, upload }

const List<Badge> allBadges = [
  Badge(id: 'first_question', title: 'First Step',      description: 'Ask your first question',       icon: 'Q',   type: BadgeType.questions),
  Badge(id: 'curious_mind',   title: 'Curious Mind',    description: 'Ask 10 questions',               icon: '10',  type: BadgeType.questions),
  Badge(id: 'deep_diver',     title: 'Deep Diver',      description: 'Ask 50 questions',               icon: '50',  type: BadgeType.questions),
  Badge(id: 'level_5',        title: 'Rising Star',     description: 'Reach level 5',                  icon: 'L5',  type: BadgeType.level),
  Badge(id: 'level_10',       title: 'Scholar',         description: 'Reach level 10',                 icon: 'L10', type: BadgeType.level),
  Badge(id: 'streak_3',       title: 'On a Roll',       description: 'Study 3 days in a row',          icon: '3D',  type: BadgeType.streak),
  Badge(id: 'streak_7',       title: 'Week Warrior',    description: 'Study 7 days in a row',          icon: '7D',  type: BadgeType.streak),
  Badge(id: 'streak_30',      title: 'Unstoppable',     description: 'Study 30 days in a row',         icon: '30D', type: BadgeType.streak),
  Badge(id: 'quiz_ace',       title: 'Quiz Ace',        description: 'Score 100% on a quiz',           icon: '100', type: BadgeType.quiz),
  Badge(id: 'uploader',       title: 'Prepared',        description: 'Upload your first document',     icon: 'UP',  type: BadgeType.upload),
  Badge(id: 'xp_500',         title: 'Getting Serious', description: 'Earn 500 XP total',              icon: '500', type: BadgeType.level),
  Badge(id: 'xp_1000',        title: 'Committed',       description: 'Earn 1000 XP total',             icon: '1K',  type: BadgeType.level),
  Badge(id: 'xp_5000',        title: 'Legend',          description: 'Earn 5000 XP total',             icon: '5K',  type: BadgeType.level),
];

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  final _firestore = FirestoreService();
  Set<String> _unlockedBadges = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadBadges();
  }

  Future<void> _loadBadges() async {
    final badges = await _firestore.loadUnlockedBadges();
    if (mounted) setState(() { _unlockedBadges = badges; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final reward = context.watch<RewardState>();
    final totalXp = reward.totalXp;
    final level = reward.level;
    final progress = reward.xpProgress;
    final xpIntoLevel = reward.xpIntoCurrentLevel;
    final xpNeeded = reward.xpForCurrentLevel;

    return Scaffold(
      backgroundColor: kBackground,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kAccentPurple))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(48, 48, 48, 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Text('Rewards',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 34, fontWeight: FontWeight.w800,
                        color: Colors.white.withOpacity(0.92),
                      )).animate().fadeIn(duration: 400.ms),

                  const SizedBox(height: 6),
                  Text('Track your progress and earn badges as you study.',
                      style: GoogleFonts.dmSans(
                          fontSize: 14, color: Colors.white.withOpacity(0.32)))
                      .animate(delay: 80.ms).fadeIn(),

                  const SizedBox(height: 40),

                  _LevelCard(
                    level: level,
                    totalXp: totalXp,
                    progress: progress,
                    xpIntoLevel: xpIntoLevel,
                    xpNeeded: xpNeeded,
                  ).animate(delay: 100.ms).fadeIn().slideY(begin: 0.06, end: 0),

                  const SizedBox(height: 32),

                  _HowItWorksCard()
                      .animate(delay: 160.ms).fadeIn(),

                  const SizedBox(height: 32),

                  Text('BADGES',
                      style: GoogleFonts.dmMono(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.28),
                          letterSpacing: 2))
                      .animate(delay: 200.ms).fadeIn(),

                  const SizedBox(height: 16),

                  LayoutBuilder(builder: (context, constraints) {
                    final cols = constraints.maxWidth > 900 ? 4
                        : constraints.maxWidth > 600 ? 3 : 2;
                    return GridView.count(
                      crossAxisCount: cols,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 1.3,
                      children: allBadges.asMap().entries.map((e) {
                        final isUnlocked = _unlockedBadges.contains(e.value.id);
                        return _BadgeCard(
                          badge: e.value,
                          isUnlocked: isUnlocked,
                        ).animate(delay: (200 + e.key * 40).ms).fadeIn();
                      }).toList(),
                    );
                  }),

                ],
              ),
            ),
    );
  }
}

// ── Level card ────────────────────────────────────────────────────────────────

class _LevelCard extends StatelessWidget {
  final int level, totalXp, xpIntoLevel, xpNeeded;
  final double progress;

  const _LevelCard({
    required this.level,
    required this.totalXp,
    required this.progress,
    required this.xpIntoLevel,
    required this.xpNeeded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: kAccentPurple.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kAccentPurple.withOpacity(0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kAccentPurple, Color(0xFF4C1D95)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: kAccentPurple.withOpacity(0.4),
                    blurRadius: 16, offset: const Offset(0, 4)),
              ],
            ),
            child: Center(
              child: Text('$level',
                  style: GoogleFonts.dmMono(
                      fontSize: 22, fontWeight: FontWeight.w900,
                      color: Colors.white)),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Level $level',
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 20, fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 4),
              Text('$totalXp XP total',
                  style: GoogleFonts.dmSans(
                      fontSize: 13, color: Colors.white.withOpacity(0.4))),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$xpIntoLevel / $xpNeeded XP',
                style: GoogleFonts.dmMono(
                    fontSize: 12, color: kAccentPurpleLight)),
            const SizedBox(height: 4),
            Text('to level ${level + 1}',
                style: GoogleFonts.dmSans(
                    fontSize: 11, color: Colors.white.withOpacity(0.3))),
          ]),
        ]),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.white.withOpacity(0.07),
            valueColor: const AlwaysStoppedAnimation<Color>(kAccentPurple),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Text('${(progress * 100).toStringAsFixed(0)}% to next level',
            style: GoogleFonts.dmSans(
                fontSize: 11, color: Colors.white.withOpacity(0.28))),
      ]),
    );
  }
}

// ── How XP works ──────────────────────────────────────────────────────────────

class _HowItWorksCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      _XpItem(label: 'Ask a relevant question',          xp: '+10 XP'),
      _XpItem(label: 'Ask an off-topic question',         xp: '+2 XP'),
      _XpItem(label: 'Every 5 meaningful questions',     xp: '+30 XP bonus'),
      _XpItem(label: 'Flash card — correct first try',   xp: '+50 XP'),
      _XpItem(label: 'Flash card — correct after retry', xp: '+30 XP'),
      _XpItem(label: 'Complete a Pomodoro session',      xp: '+20 XP'),
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('How you earn XP',
            style: GoogleFonts.playfairDisplay(
                fontSize: 16, fontWeight: FontWeight.w700,
                color: Colors.white.withOpacity(0.85))),
        const SizedBox(height: 16),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(child: Text(item.label,
                style: GoogleFonts.dmSans(
                    fontSize: 13, color: Colors.white.withOpacity(0.55)))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: kAccentPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: kAccentPurple.withOpacity(0.25)),
              ),
              child: Text(item.xp,
                  style: GoogleFonts.dmMono(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: kAccentPurpleLight)),
            ),
          ]),
        )),
      ]),
    );
  }
}

class _XpItem {
  final String label, xp;
  const _XpItem({required this.label, required this.xp});
}

// ── Badge card ────────────────────────────────────────────────────────────────

class _BadgeCard extends StatelessWidget {
  final Badge badge;
  final bool isUnlocked;

  const _BadgeCard({
    required this.badge,
    required this.isUnlocked,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isUnlocked
            ? kAccentPurple.withOpacity(0.08)
            : Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnlocked
              ? kAccentPurple.withOpacity(0.3)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: isUnlocked
                  ? kAccentPurple.withOpacity(0.2)
                  : Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isUnlocked
                    ? kAccentPurple.withOpacity(0.4)
                    : Colors.white.withOpacity(0.08),
              ),
            ),
            child: Center(
              child: isUnlocked
                  ? Text(badge.icon,
                      style: GoogleFonts.dmMono(
                          fontSize: 12, fontWeight: FontWeight.w900,
                          color: kAccentPurpleLight))
                  : Icon(Icons.lock_outline_rounded,
                      size: 18, color: Colors.white.withOpacity(0.2)),
            ),
          ),
          const SizedBox(height: 10),
          Text(badge.title,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isUnlocked
                    ? Colors.white.withOpacity(0.85)
                    : Colors.white.withOpacity(0.25),
              )),
          const SizedBox(height: 3),
          Text(badge.description,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.dmSans(
                fontSize: 10,
                color: isUnlocked
                    ? Colors.white.withOpacity(0.38)
                    : Colors.white.withOpacity(0.15),
              )),
        ],
      ),
    );
  }
}