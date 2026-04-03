import 'package:flutter/material.dart';

// ─────────────────────────── Subject ───────────────────────────
class Subject {
  final String name;
  final String icon;
  final Color color;
  final Color bg;

  const Subject({
    required this.name,
    required this.icon,
    required this.color,
    required this.bg,
  });

  String get id => name.toLowerCase().replaceAll(' ', '_');
}

// ─────────────────────────── Checkpoint ───────────────────────────
class Checkpoint {
  final int id;
  final String label;
  bool done;

  Checkpoint({required this.id, required this.label, required this.done});
}

// ─────────────────────────── Chat Message ───────────────────────────
class ChatMessage {
  final String role;
  final String content;
  final String? mode;
  final List<String> sources;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    this.mode,
    this.sources = const [],
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

// ─────────────────────────── Bot Mood ───────────────────────────
enum BotMood { idle, working, breakTime, sad }

class BotMoodData {
  final String face;
  final String label;
  final Color color;

  const BotMoodData({
    required this.face,
    required this.label,
    required this.color,
  });
}

const Map<BotMood, BotMoodData> botMoods = {
  BotMood.idle:      BotMoodData(face: '( o . o )', label: 'READY TO STUDY!',    color: Color(0xFFFACC15)),
  BotMood.working:   BotMoodData(face: '( ^ . ^ )', label: "YOU'RE CRUSHING IT!", color: Color(0xFF4ADE80)),
  BotMood.breakTime: BotMoodData(face: '( - . - )', label: 'TAKE A BREATH~',      color: Color(0xFF60A5FA)),
  BotMood.sad:       BotMoodData(face: '( T . T )', label: 'COME BACK...',         color: Color(0xFFF87171)),
};

// ─────────────────────────── Nav Items ───────────────────────────
enum NavItem { home, rewards, profile, settings }

// ─────────────────────────── Static Data ───────────────────────────
final List<Subject> subjects = [
  Subject(name: 'Biology',   icon: 'BIO', color: const Color(0xFF4ADE80), bg: const Color(0xFF052E16)),
  Subject(name: 'Physics',   icon: 'PHY', color: const Color(0xFF60A5FA), bg: const Color(0xFF0C1A3A)),
  Subject(name: 'Maths',     icon: 'MTH', color: const Color(0xFFA78BFA), bg: const Color(0xFF1E0A3C)),
  Subject(name: 'History',   icon: 'HIS', color: const Color(0xFFE879F9), bg: const Color(0xFF2E0A3A)),
  Subject(name: 'Chemistry', icon: 'CHM', color: const Color(0xFF67E8F9), bg: const Color(0xFF0A2C2E)),
  Subject(name: 'Science',   icon: 'SCI', color: const Color(0xFFA78BFA), bg: const Color(0xFF1E0A3C)),
];

List<Checkpoint> getDefaultCheckpoints() => [
  Checkpoint(id: 1, label: 'Read chapter intro',    done: true),
  Checkpoint(id: 2, label: 'Summarize key terms',   done: true),
  Checkpoint(id: 3, label: 'Practice questions',    done: false),
  Checkpoint(id: 4, label: 'Review with AI Tutor',  done: false),
];

const List<String> defaultBrainDumps = [
  'Remember to review yesterday\'s notes',
  'Check the practice paper for next week',
];