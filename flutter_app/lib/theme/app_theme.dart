import 'package:flutter/material.dart';

// ── Questify colour palette — black, grey, dark purple ──────────────────────

const Color kBackground    = Color(0xFF07070E);
const Color kSurface       = Color(0xFF0F0F1A);
const Color kSurfaceHigh   = Color(0xFF16162A);
const Color kBorder        = Color(0x1AFFFFFF);
const Color kBorderMid     = Color(0x26FFFFFF);
const Color kTextPrimary   = Color(0xEBFFFFFF);
const Color kTextSecondary = Color(0x99FFFFFF);
const Color kTextMuted     = Color(0x40FFFFFF);

// Primary accent — dark purple
const Color kAccentPurple  = Color(0xFF7C3AED);
const Color kAccentPurpleLight = Color(0xFFA78BFA);
const Color kAccentPurpleDim   = Color(0xFF4C1D95);

// Keep yellow/orange only for Bot-E and Pomodoro ring
const Color kAccentYellow  = Color(0xFFFACC15);
const Color kAccentOrange  = Color(0xFFF97316);

// Grey scale
const Color kGrey900 = Color(0xFF111118);
const Color kGrey800 = Color(0xFF1C1C2E);
const Color kGrey700 = Color(0xFF2A2A3E);
const Color kGrey600 = Color(0xFF3D3D5C);
const Color kGrey400 = Color(0xFF6B6B8A);

const double kRailWidth         = 72;
const double kRailExpandedWidth = 220;

class AppTheme {
  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBackground,
    colorScheme: const ColorScheme.dark(
      background: kBackground,
      surface: kSurface,
      primary: kAccentPurple,
      onPrimary: Colors.white,
      onBackground: kTextPrimary,
      onSurface: kTextPrimary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withOpacity(0.04),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kAccentPurple, width: 1.5),
      ),
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.22), fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    dividerColor: kBorder,
    iconTheme: const IconThemeData(color: kGrey400),
  );
}