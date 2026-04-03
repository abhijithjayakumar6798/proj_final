import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/reward_state.dart';
import 'main_shell.dart';
import 'auth_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  late AnimationController _bgController;
  late AnimationController _entryController;
  late Animation<double> _fadeIn;
  late Animation<double> _slideUp;
  late Animation<double> _logoFade;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    // Seamless infinite loop — sine/cosine never cuts
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _fadeIn = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
    );
    _slideUp = Tween(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.2, 0.9, curve: Curves.easeOut),
      ),
    );
    _logoFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );

    _entryController.forward();

    // If already logged in, skip straight to the app
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (AuthService().isLoggedIn && mounted) _goToApp();
    });
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _goToApp() {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const MainShell(),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 700),
    ));
  }

  void _goToAuth({bool signUp = false}) {
    Navigator.of(context).push(PageRouteBuilder(
      pageBuilder: (_, __, ___) => AuthScreen(startOnSignUp: signUp),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 400),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: kBackground,
      body: Stack(
        children: [
          // Animated orb background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (_, __) => CustomPaint(
                size: size,
                painter: _AmbientBgPainter(progress: _bgController.value),
              ),
            ),
          ),

          // Static grain overlay
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _GrainPainter()),
            ),
          ),

          // Scrollable content
          SingleChildScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // ── Hero — full viewport height ────────────────────────────
                SizedBox(
                  height: size.height,
                  child: Column(
                    children: [
                      // Top bar
                      FadeTransition(
                        opacity: _logoFade,
                        child: _TopBar(
                          onLogin:  () => _goToAuth(signUp: false),
                          onSignUp: () => _goToAuth(signUp: true),
                        ),
                      ),

                      // Hero text
                      Expanded(
                        child: Center(
                          child: AnimatedBuilder(
                            animation: _entryController,
                            builder: (_, __) => Transform.translate(
                              offset: Offset(0, _slideUp.value),
                              child: FadeTransition(
                                opacity: _fadeIn,
                                child: _HeroContent(
                                  onGetStarted: () => _goToAuth(signUp: true),
                                  onLearnMore: () => _scrollController.animateTo(
                                    size.height,
                                    duration: const Duration(milliseconds: 800),
                                    curve: Curves.easeInOut,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Scroll hint
                      FadeTransition(
                        opacity: _fadeIn,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 32),
                          child: _ScrollHint(),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Mission & Vision ───────────────────────────────────────
                _MissionVisionSection(size: size),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top bar ───────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final VoidCallback onLogin;
  final VoidCallback onSignUp;

  const _TopBar({required this.onLogin, required this.onSignUp});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        children: [
          // Logo — clean serif font matching old style
          Text(
            'Questify',
            style: GoogleFonts.playfairDisplay(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: onLogin,
            child: Text(
              'Log in',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: Colors.white.withOpacity(0.6),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(width: 28),
          _NavButton(label: 'Sign up', onTap: onSignUp),
        ],
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _NavButton({required this.label, required this.onTap});

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
          decoration: BoxDecoration(
            color: _hovered
                ? kAccentPurple
                : kAccentPurple.withOpacity(0.85),
            borderRadius: BorderRadius.circular(8),
            boxShadow: _hovered
                ? [BoxShadow(color: kAccentPurple.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 4))]
                : [],
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Hero content ──────────────────────────────────────────────────────────────

class _HeroContent extends StatelessWidget {
  final VoidCallback onGetStarted;
  final VoidCallback onLearnMore;

  const _HeroContent({required this.onGetStarted, required this.onLearnMore});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Headline
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.white, Color(0xFFBBBBCC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: Text(
            'Learning, Simplified.',
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 68,
              fontWeight: FontWeight.w800,
              height: 1.05,
              letterSpacing: -2,
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Subtitle
        Text(
          'A study assistant built for students who learn differently.',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(
            color: Colors.white.withOpacity(0.38),
            fontSize: 16,
            height: 1.5,
            fontWeight: FontWeight.w300,
          ),
        ),

        const SizedBox(height: 52),

        // CTA buttons
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CTAButton(
              label: 'Get started free',
              isPrimary: true,
              onTap: onGetStarted,
            ),
            const SizedBox(width: 12),
            _CTAButton(
              label: 'Learn more',
              isPrimary: false,
              onTap: onLearnMore,
            ),
          ],
        ),
      ],
    );
  }
}

class _CTAButton extends StatefulWidget {
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;
  const _CTAButton({required this.label, required this.isPrimary, required this.onTap});

  @override
  State<_CTAButton> createState() => _CTAButtonState();
}

class _CTAButtonState extends State<_CTAButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 15),
          decoration: BoxDecoration(
            color: widget.isPrimary
                ? (_hovered ? kAccentPurple : kAccentPurple.withOpacity(0.9))
                : Colors.white.withOpacity(_hovered ? 0.07 : 0.03),
            borderRadius: BorderRadius.circular(10),
            border: widget.isPrimary
                ? null
                : Border.all(color: Colors.white.withOpacity(0.12), width: 1),
            boxShadow: widget.isPrimary && _hovered
                ? [BoxShadow(color: kAccentPurple.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 6))]
                : [],
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.dmSans(
              color: widget.isPrimary
                  ? Colors.white
                  : Colors.white.withOpacity(0.6),
              fontSize: 14,
              fontWeight: widget.isPrimary ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Scroll hint ───────────────────────────────────────────────────────────────

class _ScrollHint extends StatefulWidget {
  @override
  State<_ScrollHint> createState() => _ScrollHintState();
}

class _ScrollHintState extends State<_ScrollHint>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _bounce = Tween(begin: 0.0, end: 8.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bounce,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _bounce.value),
        child: Icon(Icons.keyboard_arrow_down_rounded,
            color: Colors.white.withOpacity(0.2), size: 28),
      ),
    );
  }
}

// ── Mission & Vision ──────────────────────────────────────────────────────────

class _MissionVisionSection extends StatelessWidget {
  final Size size;
  const _MissionVisionSection({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: size.width * 0.10,
        vertical: 100,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kBackground, Color(0xFF0D0D1F), kBackground],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WHY QUESTIFY',
            style: GoogleFonts.dmMono(
              color: Colors.white.withOpacity(0.22),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 60),

          LayoutBuilder(builder: (context, constraints) {
            if (constraints.maxWidth > 700) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _MissionCard()),
                  const SizedBox(width: 28),
                  Expanded(child: _VisionCard()),
                ],
              );
            }
            return Column(children: [
              _MissionCard(),
              const SizedBox(height: 20),
              _VisionCard(),
            ]);
          }),

          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

class _MissionCard extends StatefulWidget {
  @override
  State<_MissionCard> createState() => _MissionCardState();
}

class _MissionCardState extends State<_MissionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: _hovered
              ? kAccentPurple.withOpacity(0.06)
              : Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? kAccentPurple.withOpacity(0.25)
                : Colors.white.withOpacity(0.06),
            width: 1,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Our Mission',
              style: GoogleFonts.playfairDisplay(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Text(
            'To make learning accessible and engaging for every student, '
            'especially those with ADHD. We believe the right tools can '
            'transform the way students absorb and retain knowledge. '
            'Questify removes the friction from studying by breaking down '
            'complex topics into clear, digestible answers — instantly.',
            style: GoogleFonts.dmSans(
                color: Colors.white.withOpacity(0.42), fontSize: 15, height: 1.75,
                fontWeight: FontWeight.w300),
          ),
        ]),
      ),
    );
  }
}

class _VisionCard extends StatefulWidget {
  @override
  State<_VisionCard> createState() => _VisionCardState();
}

class _VisionCardState extends State<_VisionCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: _hovered
              ? kAccentPurple.withOpacity(0.06)
              : Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _hovered
                ? kAccentPurple.withOpacity(0.25)
                : Colors.white.withOpacity(0.06),
            width: 1,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Our Vision',
              style: GoogleFonts.playfairDisplay(
                  color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          Text(
            'A world where no student is left behind because of how their '
            'brain works. We envision Questify as the study companion that '
            'grows with every student — personalised, patient, and always '
            'available. By combining cutting-edge retrieval AI with a deep '
            'understanding of ADHD, we are redefining what it means to study smart.',
            style: GoogleFonts.dmSans(
                color: Colors.white.withOpacity(0.42), fontSize: 15, height: 1.75,
                fontWeight: FontWeight.w300),
          ),
        ]),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _Stat(value: 'CRAG',  label: 'Retrieval model'),
        _StatDivider(),
        _Stat(value: '6',     label: 'Core subjects'),
        _StatDivider(),
        _Stat(value: 'ADHD',  label: 'First focused'),
        _StatDivider(),
        _Stat(value: 'Free',  label: 'To get started'),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(value,
          style: GoogleFonts.playfairDisplay(
              color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -1)),
      const SizedBox(height: 6),
      Text(label,
          style: GoogleFonts.dmSans(
              color: Colors.white.withOpacity(0.28), fontSize: 12, letterSpacing: 0.5)),
    ]);
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1, height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 44),
      color: Colors.white.withOpacity(0.08),
    );
  }
}

// ── Animated background — seamless purple/dark orbs ──────────────────────────

class _AmbientBgPainter extends CustomPainter {
  final double progress;
  _AmbientBgPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2 * pi;

    final orbs = [
      _OrbData(x: 0.18 + 0.07 * sin(t * 0.7),  y: 0.28 + 0.06 * cos(t * 0.5),
          radius: size.width * 0.38, color: const Color(0xFF4C1D95).withOpacity(0.22)),
      _OrbData(x: 0.78 + 0.06 * cos(t * 0.6),  y: 0.22 + 0.07 * sin(t * 0.4),
          radius: size.width * 0.30, color: const Color(0xFF7C3AED).withOpacity(0.16)),
      _OrbData(x: 0.50 + 0.05 * sin(t * 0.9 + 1), y: 0.72 + 0.06 * cos(t * 0.7 + 1),
          radius: size.width * 0.26, color: const Color(0xFF2D1B69).withOpacity(0.18)),
      _OrbData(x: 0.88 + 0.04 * cos(t * 1.1 + 2), y: 0.60 + 0.05 * sin(t * 0.8 + 2),
          radius: size.width * 0.22, color: const Color(0xFF5B21B6).withOpacity(0.14)),
      _OrbData(x: 0.12 + 0.05 * sin(t * 0.5 + 3), y: 0.75 + 0.06 * cos(t * 0.9 + 3),
          radius: size.width * 0.20, color: const Color(0xFF1E0A3C).withOpacity(0.20)),
    ];

    for (final orb in orbs) {
      final center = Offset(orb.x * size.width, orb.y * size.height);
      canvas.drawCircle(center, orb.radius,
          Paint()..shader = RadialGradient(
            colors: [orb.color, orb.color.withOpacity(0)],
          ).createShader(Rect.fromCircle(center: center, radius: orb.radius)));
    }
  }

  @override
  bool shouldRepaint(_AmbientBgPainter old) => old.progress != progress;
}

class _OrbData {
  final double x, y, radius;
  final Color color;
  _OrbData({required this.x, required this.y, required this.radius, required this.color});
}

class _GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.012);
    final rng = Random(99);
    for (int i = 0; i < 4000; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 0.7, paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GrainPainter old) => false;
}