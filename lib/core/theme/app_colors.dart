import 'package:flutter/material.dart';

class AppColors {
  // Primary Engineering Palette
  static const Color primary = Color(0xFFF59E0B); // Amber / Construction Gold
  static const Color primaryDark = Color(0xFFD97706);
  static const Color primaryLight = Color(0xFFFDE68A);

  // Secondary Accents
  static const Color secondary = Color(0xFF0EA5E9); // Modern Sky Blue
  static const Color teal = Color(0xFF14B8A6);
  static const Color emerald = Color(0xFF10B981); // Success / Completed
  static const Color rose = Color(0xFFF43F5E); // Danger / Overdue
  static const Color purple = Color(0xFF8B5CF6);

  // Dark Theme Backgrounds & Surfaces (High-End Engineering Slate)
  static const Color background = Color(0xFF0B111E);
  static const Color surface = Color(0xFF131D2F);
  static const Color card = Color(0xFF1A263B);
  static const Color cardBorder = Color(0xFF263750);
  static const Color inputBackground = Color(0xFF0F172A);

  // Text Colors (Enhanced High-Contrast for Mobile / Outdoor Sunlight)
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFCBD5E1); // Bright clear silver
  static const Color textMuted = Color(
    0xFF94A3B8,
  ); // Readable medium slate (never invisible)

  // Status Colors
  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusInProgress = Color(0xFF0EA5E9);
  static const Color statusCompleted = Color(0xFF10B981);
  static const Color statusOverdue = Color(0xFFEF4444);
  static const Color statusSubmitted = Color(0xFF8B5CF6);
}
