import 'package:flutter/material.dart';

class AppColors {
  // Primary Engineering Palette
  static const Color primary = Color(0xFFF59E0B); // Amber / Construction Gold
  static const Color primaryDark = Color(0xFFD97706);
  static const Color primaryLight = Color(0xFFFDE68A);

  // Modern Apple Light Engineering System Palette (UI/UX Redesign)
  static const Color royalBlue = Color(
    0xFF1D4ED8,
  ); // Royal Blue for crisp engineering authority
  static const Color royalBlueDark = Color(0xFF1E40AF);
  static const Color royalBlue50 = Color(0xFFEFF6FF);

  // Secondary Accents
  static const Color secondary = Color(
    0xFF0284C7,
  ); // Sky Blue (Higher contrast than 0EA5E9)
  static const Color teal = Color(0xFF0D9488);
  static const Color emerald = Color(
    0xFF059669,
  ); // High-contrast Success / Completed
  static const Color rose = Color(0xFFDC2626); // High-contrast Danger / Overdue
  static const Color purple = Color(0xFF7C3AED);

  // Surfaces & Backgrounds (Apple Light Engineering System Defaults)
  static const Color background = Color(
    0xFFF8FAFC,
  ); // Crisp Light Slate Background
  static const Color surface = Color(0xFFFFFFFF); // Pure White Surface
  static const Color card = Color(0xFFFFFFFF); // Pure White Card
  static const Color cardBorder = Color(0xFFE2E8F0); // Subtle Crisp Border
  static const Color inputBackground = Color(
    0xFFFFFFFF,
  ); // Pure White Input Fill

  // Text Colors (High-Contrast Guaranteed Legibility for Outdoor Sunlight)
  static const Color textPrimary = Color(
    0xFF0F172A,
  ); // Ultra-Dark Navy Slate (Never White!)
  static const Color textSecondary = Color(0xFF334155); // Dark Charcoal Slate
  static const Color textMuted = Color(
    0xFF64748B,
  ); // Accessible Slate (Never Faint/Invisible)

  // Status Colors
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusInProgress = Color(0xFF0284C7);
  static const Color statusCompleted = Color(0xFF059669);
  static const Color statusOverdue = Color(0xFFDC2626);
  static const Color statusSubmitted = Color(0xFF7C3AED);

  // Preserved Dark Tokens (For Dark Theme Fallback)
  static const Color darkBackground = Color(0xFF0B111E);
  static const Color darkSurface = Color(0xFF131D2F);
  static const Color darkCard = Color(0xFF1A263B);
  static const Color darkCardBorder = Color(0xFF263750);
  static const Color darkInputBackground = Color(0xFF0F172A);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Light Tokens Aliases (Backward Compatibility)
  static const Color lightBg = Color(0xFFF8FAFC);
  static const Color lightCanvas = Color(0xFFEEF2F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSub = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);

  static const Color lightTextMain = Color(0xFF0F172A);
  static const Color lightTextSub = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  static const Color lightSuccess = Color(0xFF059669);
  static const Color lightSuccess50 = Color(0xFFECFDF5);
  static const Color lightDanger = Color(0xFFDC2626);
  static const Color lightDanger50 = Color(0xFFFEF2F2);
  static const Color lightWarning = Color(0xFFD97706);
  static const Color lightWarning50 = Color(0xFFFFFBEB);

  // Apple Frosted Glass / Glassmorphism Identity Tokens
  static Color glassSurface = Colors.white.withValues(alpha: 0.88);
  static Color glassSurfaceSub = const Color(
    0xFFF1F5F9,
  ).withValues(alpha: 0.82);
  static Color glassBorder = Colors.white.withValues(alpha: 0.85);
  static Color glassBorderSubtle = const Color(
    0xFFCBD5E1,
  ).withValues(alpha: 0.6);
}
