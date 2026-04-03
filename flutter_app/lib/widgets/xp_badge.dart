import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/reward_state.dart';

class XpBadgeWidget extends StatefulWidget {
  final VoidCallback? onViewRewards;
  const XpBadgeWidget({super.key, this.onViewRewards});

  @override
  State<XpBadgeWidget> createState() => _XpBadgeWidgetState();
}

class _XpBadgeWidgetState extends State<XpBadgeWidget> with SingleTickerProviderStateMixin {
  late AnimationController _ringCtrl;
  late Animation<double> _ringAnim;
  double _prevProgress = 0;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _ringAnim = Tween<double>(begin: 0, end: 0).animate(
        CurvedAnimation(parent: _ringCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() { _ringCtrl.dispose(); super.dispose(); }

  void _showXpPopup(BuildContext context, RewardState reward, VoidCallback? onViewRewards) {
    showDialog(
      context: context,
      builder: (_) => _XpPopupDialog(reward: reward, onViewRewards: onViewRewards),
    );
  }

  void _animateRing(double newProgress) {
    _ringAnim = Tween<double>(begin: _prevProgress, end: newProgress)
        .animate(CurvedAnimation(parent: _ringCtrl, curve: Curves.easeOut));
    _ringCtrl.forward(from: 0);
    _prevProgress = newProgress;
  }

  @override
  Widget build(BuildContext context) {
    final reward = context.watch<RewardState>();
    final progress = reward.xpProgress;
    final level = reward.level;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if ((progress - _prevProgress).abs() > 0.001) _animateRing(progress);
    });

    return GestureDetector(
      onTap: () => _showXpPopup(context, reward, widget.onViewRewards),
      child: Tooltip(
        message: 'Tap for XP details',
        child: SizedBox(
          width: 48, height: 48,
          child: AnimatedBuilder(
            animation: _ringAnim,
            builder: (_, __) => CustomPaint(
              painter: _XpRingPainter(progress: _ringAnim.value, level: level),
              child: Center(child: _PixelStar(level: level)),
            ),
          ),
        ),
      ),
    );
  }
}

class _XpRingPainter extends CustomPainter {
  final double progress;
  final int level;
  _XpRingPainter({required this.progress, required this.level});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    canvas.drawCircle(center, radius,
        Paint()..color = const Color(0xFF2A2A2A)..style = PaintingStyle.stroke..strokeWidth = 5);
    if (progress > 0) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
          -pi / 2, 2 * pi * progress, false,
          Paint()..color = const Color(0xFF22C55E)..style = PaintingStyle.stroke..strokeWidth = 5..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_XpRingPainter old) => old.progress != progress;
}

class _PixelStar extends StatelessWidget {
  final int level;
  const _PixelStar({required this.level});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30, height: 30,
      child: CustomPaint(
        painter: _StarPainter(),
        child: Center(
          child: Text('$level',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 10,
                  fontWeight: FontWeight.w900, color: Color(0xFF1A1A1A))),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Path star(double cx, double cy, double outer, double inner, int pts) {
      final path = Path();
      for (int i = 0; i < pts * 2; i++) {
        final r = i.isEven ? outer : inner;
        final a = (i * pi / pts) - pi / 2;
        final x = cx + r * cos(a);
        final y = cy + r * sin(a);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      return path..close();
    }
    final cx = size.width / 2, cy = size.height / 2, r = size.width / 2;
    canvas.drawPath(star(cx + 1.2, cy + 1.2, r, r * 0.42, 5),
        Paint()..color = const Color(0xFFB45309));
    canvas.drawPath(star(cx, cy, r, r * 0.42, 5),
        Paint()..color = const Color(0xFFFBBF24));
  }

  @override
  bool shouldRepaint(_StarPainter old) => false;
}

// ── XP Pop animation ──────────────────────────────────────────────────────

class XpPopAnimation extends StatefulWidget {
  final int xp;
  final VoidCallback onDone;
  const XpPopAnimation({super.key, required this.xp, required this.onDone});

  @override
  State<XpPopAnimation> createState() => _XpPopAnimationState();
}

class _XpPopAnimationState extends State<XpPopAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Animation<double> _translateY;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _opacity = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_ctrl);
    _translateY = Tween(begin: 0.0, end: -40.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward().then((_) => widget.onDone());
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _translateY.value),
        child: Opacity(
          opacity: _opacity.value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [BoxShadow(color: const Color(0xFF22C55E).withOpacity(0.5), blurRadius: 8)],
            ),
            child: Text('+${widget.xp} XP',
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w900,
                    fontSize: 12, color: Colors.white, letterSpacing: 1)),
          ),
        ),
      ),
    );
  }
}

// ── Level up overlay ──────────────────────────────────────────────────────

class LevelUpOverlay extends StatefulWidget {
  final int fromLevel;
  final int toLevel;
  final VoidCallback onDone;
  const LevelUpOverlay({super.key, required this.fromLevel, required this.toLevel, required this.onDone});

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();
}

class _LevelUpOverlayState extends State<LevelUpOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;
  bool _showNew = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _scale   = Tween(begin: 0.6, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _opacity = Tween(begin: 0.0, end: 1.0).animate(_ctrl);
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 1200), () { if (mounted) setState(() => _showNew = true); });
    Future.delayed(const Duration(milliseconds: 2800), () { if (mounted) widget.onDone(); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Opacity(
        opacity: _opacity.value,
        child: Container(
          color: Colors.black.withOpacity(0.7),
          child: Center(
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFBBF24), width: 2),
                  boxShadow: [BoxShadow(color: const Color(0xFFFBBF24).withOpacity(0.3), blurRadius: 30, spreadRadius: 5)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('LEVEL UP',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 13, fontWeight: FontWeight.w900,
                            color: Color(0xFFFBBF24), letterSpacing: 4)),
                    const SizedBox(height: 20),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                      child: Text(_showNew ? '${widget.toLevel}' : '${widget.fromLevel}',
                          key: ValueKey(_showNew),
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 64,
                              fontWeight: FontWeight.w900, color: Color(0xFFFBBF24))),
                    ),
                    const SizedBox(height: 8),
                    Text(_showNew ? 'Keep it up!' : '',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13, fontFamily: 'monospace')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Badge unlock overlay ──────────────────────────────────────────────────

class BadgeUnlockOverlay extends StatefulWidget {
  final String badgeTitle;
  final String badgeIcon;
  final String badgeDescription;
  final VoidCallback onDone;
  const BadgeUnlockOverlay({
    super.key,
    required this.badgeTitle,
    required this.badgeIcon,
    required this.badgeDescription,
    required this.onDone,
  });

  @override
  State<BadgeUnlockOverlay> createState() => _BadgeUnlockOverlayState();
}

class _BadgeUnlockOverlayState extends State<BadgeUnlockOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl    = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _scale   = Tween(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _opacity = Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 2500), () { if (mounted) widget.onDone(); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Opacity(
        opacity: _opacity.value,
        child: Container(
          color: Colors.black.withOpacity(0.6),
          child: Center(
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF7C3AED), width: 2),
                  boxShadow: [BoxShadow(
                      color: const Color(0xFF7C3AED).withOpacity(0.4),
                      blurRadius: 40, spreadRadius: 5)],
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('BADGE UNLOCKED',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 11,
                          fontWeight: FontWeight.w900, color: Color(0xFFA78BFA), letterSpacing: 3)),
                  const SizedBox(height: 20),
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.5), width: 2),
                      boxShadow: [BoxShadow(
                          color: const Color(0xFF7C3AED).withOpacity(0.3),
                          blurRadius: 20)],
                    ),
                    child: Center(
                      child: Text(widget.badgeIcon,
                          style: GoogleFonts.dmMono(fontSize: 20,
                              fontWeight: FontWeight.w900, color: const Color(0xFFA78BFA))),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(widget.badgeTitle,
                      style: GoogleFonts.playfairDisplay(fontSize: 22,
                          fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 6),
                  Text(widget.badgeDescription,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.dmSans(fontSize: 13,
                          color: Colors.white.withOpacity(0.45))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── XP popup dialog ───────────────────────────────────────────────────────────

class _XpPopupDialog extends StatelessWidget {
  final RewardState reward;
  final VoidCallback? onViewRewards;
  const _XpPopupDialog({required this.reward, this.onViewRewards});

  @override
  Widget build(BuildContext context) {
    final level    = reward.level;
    final totalXp  = reward.totalXp;
    final progress = reward.xpProgress;
    final xpInto   = reward.xpIntoCurrentLevel;
    final xpNeeded = reward.xpForCurrentLevel;
    final xpToNext = xpNeeded - xpInto;

    return Dialog(
      backgroundColor: const Color(0xFF0F0F1A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: const Color(0xFF7C3AED).withOpacity(0.3)),
      ),
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: const Color(0xFF7C3AED).withOpacity(0.4),
                    blurRadius: 20, offset: const Offset(0, 4))],
              ),
              child: Center(child: Text('$level',
                  style: GoogleFonts.dmMono(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white))),
            ),
            const SizedBox(height: 16),
            Text('Level $level',
                style: GoogleFonts.playfairDisplay(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 4),
            Text('$totalXp XP total',
                style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white.withOpacity(0.38))),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Progress to level ${level + 1}',
                  style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.5))),
              Text('$xpInto / $xpNeeded',
                  style: GoogleFonts.dmMono(fontSize: 11, color: const Color(0xFFA78BFA))),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.white.withOpacity(0.07),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF7C3AED)),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 8),
            Text('$xpToNext XP to next level',
                style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.3))),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () { Navigator.pop(context); onViewRewards?.call(); },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: Text('View all rewards',
                      style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}