import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/theme.dart';
import '../models/app_settings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppSettingsScope.of(context);
    final s     = scope.settings;
    void up(AppSettingsData n) => scope.onChanged(n);

    return Scaffold(
      backgroundColor: kBackground,
      body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(48, 48, 48, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  'Settings',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withOpacity(0.92),
                  ),
                ).animate().fadeIn(duration: 400.ms),

                const SizedBox(height: 6),

                Text(
                  'Customise your study experience',
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.3),
                  ),
                ).animate(delay: 80.ms).fadeIn(),

                const SizedBox(height: 40),

                // ── Timer ────────────────────────────────────────────────
                _Section(title: 'Timer', children: [
                  _SliderTile(
                    label:     'Focus duration',
                    value:     s.pomoDuration.toDouble(),
                    min: 5, max: 60, divisions: 11,
                    display:   '${s.pomoDuration} min',
                    onChanged: (v) => up(s.copyWith(pomoDuration: v.round())),
                  ),
                  _SliderTile(
                    label:     'Break duration',
                    value:     s.breakDuration.toDouble(),
                    min: 1, max: 30, divisions: 29,
                    display:   '${s.breakDuration} min',
                    onChanged: (v) => up(s.copyWith(breakDuration: v.round())),
                  ),
                  _ToggleTile(
                    label:    'Auto-start break',
                    subtitle: 'Automatically begin break when timer ends',
                    value:    s.autoBreak,
                    onChanged: (v) => up(s.copyWith(autoBreak: v)),
                  ),
                ]).animate(delay: 120.ms).fadeIn(),

                const SizedBox(height: 20),

                // ── Notifications ────────────────────────────────────────
                _Section(title: 'Notifications', children: [
                  _ToggleTile(
                    label:    'Push notifications',
                    subtitle: 'Daily reminders to start your study session',
                    value:    s.notifications,
                    onChanged: (v) => up(s.copyWith(notifications: v)),
                  ),
                  _ToggleTile(
                    label:    'Sound effects',
                    subtitle: 'Play a sound when the timer ends',
                    value:    s.soundEffects,
                    onChanged: (v) => up(s.copyWith(soundEffects: v)),
                  ),
                ]).animate(delay: 160.ms).fadeIn(),

                const SizedBox(height: 20),

                // ── Account ──────────────────────────────────────────────
                _Section(title: 'Account', children: [
                  _ActionTile(label: 'Change password',   icon: Icons.lock_outline_rounded),
                  _ActionTile(label: 'Export study data', icon: Icons.download_outlined),
                  _ActionTile(label: 'Delete account',    icon: Icons.delete_outline_rounded, danger: true),
                ]).animate(delay: 200.ms).fadeIn(),

              ],
            ),
      ),
    );
  }
}

// ── Section wrapper ──────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: GoogleFonts.dmMono(
            fontSize: 10,
            color: Colors.white.withOpacity(0.28),
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            children: children.asMap().entries.map((e) => Column(children: [
              e.value,
              if (e.key < children.length - 1)
                Divider(height: 1, color: Colors.white.withOpacity(0.05)),
            ])).toList(),
          ),
        ),
      ],
    );
  }
}

// ── Toggle tile ──────────────────────────────────────────────────────────────

class _ToggleTile extends StatelessWidget {
  final String label, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleTile({required this.label, required this.subtitle,
      required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.8))),
          const SizedBox(height: 2),
          Text(subtitle, style: GoogleFonts.dmSans(fontSize: 12, color: Colors.white.withOpacity(0.3))),
        ])),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: kAccentPurple,
          inactiveTrackColor: Colors.white.withOpacity(0.08),
          inactiveThumbColor: Colors.white.withOpacity(0.3),
        ),
      ]),
    );
  }
}

// ── Slider tile ──────────────────────────────────────────────────────────────

class _SliderTile extends StatelessWidget {
  final String label, display;
  final double value, min, max;
  final int divisions;
  final ValueChanged<double> onChanged;
  const _SliderTile({required this.label, required this.value, required this.min,
      required this.max, required this.divisions, required this.display,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: GoogleFonts.dmSans(fontSize: 14, color: Colors.white.withOpacity(0.8))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: kAccentPurple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kAccentPurple.withOpacity(0.25)),
            ),
            child: Text(display,
                style: GoogleFonts.dmMono(fontSize: 12, color: kAccentPurpleLight)),
          ),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor:   kAccentPurple,
            inactiveTrackColor: Colors.white.withOpacity(0.08),
            thumbColor:         kAccentPurple,
            overlayColor:       kAccentPurple.withOpacity(0.1),
            trackHeight: 3,
          ),
          child: Slider(value: value, min: min, max: max,
              divisions: divisions, onChanged: onChanged),
        ),
      ]),
    );
  }
}

// ── Action tile ──────────────────────────────────────────────────────────────

class _ActionTile extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool danger;
  const _ActionTile({required this.label, required this.icon, this.danger = false});

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.danger
        ? const Color(0xFFF87171)
        : Colors.white.withOpacity(0.7);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: _hovered ? Colors.white.withOpacity(0.03) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(children: [
          Icon(widget.icon, size: 18, color: color.withOpacity(0.6)),
          const SizedBox(width: 12),
          Text(widget.label,
              style: GoogleFonts.dmSans(fontSize: 14, color: color)),
          const Spacer(),
          Icon(Icons.chevron_right_rounded,
              size: 18, color: Colors.white.withOpacity(0.12)),
        ]),
      ),
    );
  }
}