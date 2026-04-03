import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/theme.dart';

/// GitHub-style activity heatmap showing 26 weeks of learning activity.
class StreakHeatmap extends StatefulWidget {
  final Map<DateTime, int> activityData;
  final int currentStreak;
  final int longestStreak;

  const StreakHeatmap({
    super.key,
    required this.activityData,
    required this.currentStreak,
    required this.longestStreak,
  });

  @override
  State<StreakHeatmap> createState() => _StreakHeatmapState();
}

class _StreakHeatmapState extends State<StreakHeatmap> {
  DateTime? _hoveredDate;

  static const _empty = Color(0xFF1E1E22);
  static const _levels = [
    Color(0xFF1E0A3C),
    Color(0xFF3B1580),
    Color(0xFF5B21B6),
    Color(0xFF7C3AED),
    Color(0xFFA78BFA),
  ];

  Color _colorFor(int count) {
    if (count <= 0) return _empty;
    return _levels[(count - 1).clamp(0, _levels.length - 1)];
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _countFor(DateTime date) {
    for (final k in widget.activityData.keys) {
      if (_sameDay(k, date)) return widget.activityData[k]!;
    }
    return 0;
  }

  /// Build 26 weeks of Mon–Sun columns ending with the current week.
  List<List<DateTime>> _buildGrid() {
    final today = DateTime.now();
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final startMonday = thisMonday.subtract(const Duration(days: 25 * 7));
    return List.generate(
      26,
      (w) => List.generate(
        7,
        (d) => startMonday.add(Duration(days: w * 7 + d)),
      ),
    );
  }

  static const _monthNames = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final weeks = _buildGrid();
    const cellSize = 12.0;
    const gap = 3.0;
    const dayLabelW = 18.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Row(
            children: [
              Text(
                'Learning Streak',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
              const Spacer(),
              _StreakBadge(icon: '🔥', value: '${widget.currentStreak}d', label: 'current'),
              const SizedBox(width: 10),
              _StreakBadge(icon: '⚡', value: '${widget.longestStreak}d', label: 'best'),
            ],
          ),

          const SizedBox(height: 20),

          // ── Grid ────────────────────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Month labels row
                Padding(
                  padding: const EdgeInsets.only(left: dayLabelW + 4),
                  child: Row(
                    children: List.generate(weeks.length, (i) {
                      final first = weeks[i].first;
                      final show = first.day <= 7;
                      return SizedBox(
                        width: cellSize + gap,
                        child: show
                            ? Text(
                                _monthNames[first.month - 1],
                                style: GoogleFonts.dmSans(
                                  fontSize: 9,
                                  color: Colors.white.withOpacity(0.4),
                                ),
                              )
                            : const SizedBox.shrink(),
                      );
                    }),
                  ),
                ),

                const SizedBox(height: 4),

                // Day labels + week columns
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Mon/Wed/Fri labels
                    Column(
                      children: ['M', '', 'W', '', 'F', '', 'S'].map((d) {
                        return SizedBox(
                          width: dayLabelW,
                          height: cellSize + gap,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              d,
                              style: GoogleFonts.dmSans(
                                fontSize: 8,
                                color: Colors.white.withOpacity(0.3),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(width: 4),

                    // Weeks
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: weeks.map((week) {
                        return Padding(
                          padding: const EdgeInsets.only(right: gap),
                          child: Column(
                            children: week.map((date) {
                              final today = DateTime.now();
                              final isFuture = date.isAfter(
                                  DateTime(today.year, today.month, today.day));
                              final count = isFuture ? 0 : _countFor(date);
                              final hovered = _hoveredDate != null &&
                                  _sameDay(date, _hoveredDate!);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: gap),
                                child: MouseRegion(
                                  onEnter: (_) =>
                                      setState(() => _hoveredDate = date),
                                  onExit: (_) =>
                                      setState(() => _hoveredDate = null),
                                  child: Tooltip(
                                    message: isFuture
                                        ? ''
                                        : count == 0
                                            ? '${_fmtDate(date)} — no sessions'
                                            : '${_fmtDate(date)} — $count session${count == 1 ? '' : 's'}',
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 120),
                                      width: cellSize,
                                      height: cellSize,
                                      decoration: BoxDecoration(
                                        color: isFuture
                                            ? Colors.transparent
                                            : _colorFor(count),
                                        borderRadius: BorderRadius.circular(3),
                                        border: hovered && !isFuture
                                            ? Border.all(
                                                color:
                                                    kAccentYellow.withOpacity(0.9),
                                                width: 1,
                                              )
                                            : null,
                                        boxShadow: hovered && count > 0
                                            ? [
                                                BoxShadow(
                                                  color: kAccentYellow
                                                      .withOpacity(0.4),
                                                  blurRadius: 5,
                                                )
                                              ]
                                            : null,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Legend ──────────────────────────────────────────────────────
          Row(
            children: [
              Text('Less',
                  style: GoogleFonts.dmSans(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.3))),
              const SizedBox(width: 5),
              ...[_empty, ..._levels].map(
                (c) => Container(
                  width: 11,
                  height: 11,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ),
              Text('More',
                  style: GoogleFonts.dmSans(
                      fontSize: 10,
                      color: Colors.white.withOpacity(0.3))),
            ],
          ),
        ],
      ),
    );
  }

  String _fmtDate(DateTime d) =>
      '${_monthNames[d.month - 1]} ${d.day}, ${d.year}';
}

// ── Badge ────────────────────────────────────────────────────────────────────

class _StreakBadge extends StatelessWidget {
  final String icon;
  final String value;
  final String label;

  const _StreakBadge(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kAccentPurple.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kAccentPurple.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value,
                  style: GoogleFonts.dmMono(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kAccentPurpleLight)),
              Text(label,
                  style: GoogleFonts.dmSans(
                      fontSize: 9,
                      color: Colors.white.withOpacity(0.3))),
            ],
          ),
        ],
      ),
    );
  }
}