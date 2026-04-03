import 'package:flutter/material.dart';

class AccentOption {
  final String label;
  final Color color;
  const AccentOption(this.label, this.color);
}

const List<AccentOption> kAccentOptions = [
  AccentOption('Amber',  Color(0xFFFACC15)),
  AccentOption('Orange', Color(0xFFF97316)),
  AccentOption('Sky',    Color(0xFF38BDF8)),
  AccentOption('Green',  Color(0xFF4ADE80)),
  AccentOption('Purple', Color(0xFFA78BFA)),
  AccentOption('Pink',   Color(0xFFF472B6)),
  AccentOption('Red',    Color(0xFFF87171)),
  AccentOption('Teal',   Color(0xFF2DD4BF)),
];

class AppSettingsData {
  final int pomoDuration;
  final int breakDuration;
  final bool autoBreak;
  final bool notifications;
  final bool soundEffects;
  final Color accentColor;

  const AppSettingsData({
    this.pomoDuration  = 25,
    this.breakDuration = 5,
    this.autoBreak     = true,
    this.notifications = true,
    this.soundEffects  = false,
    this.accentColor   = const Color(0xFFFACC15),
  });

  AppSettingsData copyWith({
    int?   pomoDuration,
    int?   breakDuration,
    bool?  autoBreak,
    bool?  notifications,
    bool?  soundEffects,
    Color? accentColor,
  }) => AppSettingsData(
    pomoDuration:  pomoDuration  ?? this.pomoDuration,
    breakDuration: breakDuration ?? this.breakDuration,
    autoBreak:     autoBreak     ?? this.autoBreak,
    notifications: notifications ?? this.notifications,
    soundEffects:  soundEffects  ?? this.soundEffects,
    accentColor:   accentColor   ?? this.accentColor,
  );
}

class AppSettingsScope extends InheritedWidget {
  final AppSettingsData settings;
  final ValueChanged<AppSettingsData> onChanged;

  const AppSettingsScope({
    super.key,
    required this.settings,
    required this.onChanged,
    required super.child,
  });

  static AppSettingsScope of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
    assert(s != null, 'No AppSettingsScope found');
    return s!;
  }

  @override
  bool updateShouldNotify(AppSettingsScope old) => settings != old.settings;
}