import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/theme.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/models.dart';
import '../models/app_settings.dart';
import '../services/reward_state.dart';

class PomodoroTimer extends StatefulWidget {
  final ValueChanged<BotMood> onMoodChange;
  const PomodoroTimer({super.key, required this.onMoodChange});

  @override
  State<PomodoroTimer> createState() => _PomodoroTimerState();
}

class _PomodoroTimerState extends State<PomodoroTimer> {
  int  _seconds  = 25 * 60;
  bool _running  = false;
  bool _isBreak  = false;
  Timer? _timer;

  int _lastWork  = 25 * 60;
  int _lastBreak = 5  * 60;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppSettingsScope.of(context).settings;
    final newWork  = s.pomoDuration  * 60;
    final newBreak = s.breakDuration * 60;

    if (!_running) {
      if (!_isBreak && newWork != _lastWork) {
        setState(() => _seconds = newWork);
      } else if (_isBreak && newBreak != _lastBreak) {
        setState(() => _seconds = newBreak);
      }
    }
    _lastWork  = newWork;
    _lastBreak = newBreak;
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  void _toggle() {
    setState(() => _running = !_running);
    if (_running) {
      widget.onMoodChange(BotMood.working);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() {
          if (_seconds <= 1) {
            _timer?.cancel();
            _running = false;

            // ── Session completed ──────────────────────────────────────
            if (!_isBreak) {
              // A full focus session just finished — record it
              final durationMinutes = _lastWork ~/ 60;
              context.read<RewardState>().recordPomodoroSession(
                subject: 'general',
                durationMinutes: durationMinutes,
              );
            }

            _isBreak = !_isBreak;
            _seconds = _isBreak ? _lastBreak : _lastWork;
            widget.onMoodChange(BotMood.breakTime);
          } else {
            _seconds--;
          }
        });
      });
    } else {
      _timer?.cancel();
      final total = _isBreak ? _lastBreak : _lastWork;
      widget.onMoodChange(_seconds < total ? BotMood.sad : BotMood.idle);
    }
  }

  void _reset() {
    _timer?.cancel();
    setState(() { _running = false; _isBreak = false; _seconds = _lastWork; });
    widget.onMoodChange(BotMood.idle);
  }

  String get _fmt {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds %  60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  double get _progress {
    final total = _isBreak ? _lastBreak : _lastWork;
    return (total - _seconds) / total;
  }

  Color get _ringColor => _isBreak ? const Color(0xFF60A5FA) : const Color(0xFF7C3AED);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: 140, height: 140,
          child: Stack(alignment: Alignment.center, children: [
            CustomPaint(size: const Size(140, 140),
                painter: _RingPainter(progress: _progress, color: _ringColor)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 400),
                style: GoogleFonts.dmMono(
                  fontSize: 28, fontWeight: FontWeight.w600, color: _ringColor,
                  shadows: [Shadow(color: _ringColor.withOpacity(0.4), blurRadius: 14)],
                ),
                child: Text(_fmt),
              ),
              const SizedBox(height: 2),
              Text(_isBreak ? 'BREAK' : 'FOCUS',
                  style: GoogleFonts.dmSans(fontSize: 9, color: Colors.white.withOpacity(0.4), letterSpacing: 1.5)),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          GestureDetector(
            onTap: _toggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              decoration: BoxDecoration(
                color: (_running ? const Color(0xFFF87171) : const Color(0xFF7C3AED)).withOpacity(0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: (_running ? const Color(0xFFF87171) : const Color(0xFF7C3AED)).withOpacity(0.2)),
              ),
              child: Text(
                _running ? '⏸  Pause' : '▶  Start',
                style: GoogleFonts.dmSans(
                  color: _running ? const Color(0xFFF87171) : const Color(0xFF7C3AED),
                  fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _reset,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Text('↺', style: GoogleFonts.dmSans(color: Colors.white.withOpacity(0.4), fontSize: 16)),
            ),
          ),
        ]),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _RingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 8;
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 7..color = Colors.white.withOpacity(0.07));
    if (progress > 0) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2, 2 * pi * progress, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = 7..strokeCap = StrokeCap.round..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress || old.color != color;
}