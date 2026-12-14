import 'package:flutter/material.dart';

/// MTI Engineering Solutions — Official 3-Tier Design Token System
/// Derived from MTI brand identity (Midnight Navy + Electric Cobalt + Crimson Accent)
/// and Swiss Industrial Minimalism for high-contrast field readability (WCAG AA >= 4.5:1).
class AppColors {
  // ===========================================================================
  // TIER 1: BRAND & PRIMARY TOKENS (Exact NewMockup UI Spec)
  // ===========================================================================
  static const Color brandNavy = Color(0xFF101828); // Deep Ink / Headings
  static const Color brandNavyElevated = Color(0xFF1D2939);
  static const Color brandCrimson = Color(0xFFD6283A); // MTI Red Accent (FABs, AI bar, alerts)
  static const Color accent = Color(0xFFD6283A);
  static const Color accentDark = Color(0xFFB01F31);

  static const Color primary = Color(0xFF1F4FD8); // MTI Royal Blue (Primary CTA, Active Tabs)
  static const Color primaryDark = Color(0xFF173EB0);
  static const Color primaryLight = Color(0xFFE4ECFF);
  static const Color primarySoft = Color(0xFFE4ECFF);

  // Engineering Authority Blue Aliases (Backward Compatible)
  static const Color royalBlue = Color(0xFF1F4FD8);
  static const Color royalBlueDark = Color(0xFF173EB0);
  static const Color royalBlue50 = Color(0xFFE4ECFF);

  // Secondary & Semantic Accents (WCAG AA >= 4.5:1 outdoor contrast)
  static const Color neonBlue = Color(0xFFD5DCE9); // Legacy alias -> clean cardBorder
  static const Color neonBlueSoft = Color(0xFFE4ECFF);
  static const Color secondary = Color(0xFF1F4FD8);
  static const Color teal = Color(0xFF0D9488);
  static const Color emerald = Color(0xFF0B6B4A); // Success / Online / Checked-In
  static const Color emeraldSoft = Color(0xFFDDF4EA);
  static const Color amber = Color(0xFF8A4B06); // Warning / Late / Pending
  static const Color amberSoft = Color(0xFFFDEBD0);
  static const Color rose = Color(0xFFA31B2B); // Danger / Overdue
  static const Color roseSoft = Color(0xFFFFF5F6);
  static const Color purple = Color(0xFF4F46E5);

  // ===========================================================================
  // TIER 2: SEMANTIC SURFACES & BORDERS (Exact NewMockup 2-Layer Card Spec)
  // ===========================================================================
  static const Color background = Color(0xFFF2F4F9); // Cool Bluish-Gray Canvas
  static const Color surface = Color(0xFFFFFFFF); // Pure White Card Surface
  static const Color surfaceSubtle = Color(0xFFF2F4F9);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFD5DCE9); // 1px Crisp Card Border
  static const Color cardEdge = Color(0xFFE3E8F2); // 2px Solid Bottom Edge Shadow
  static const Color outline = Color(0xFFC5CEE0); // 1.5px Tabs & Inputs Border
  static const Color divider = Color(0xFFE3E8F2);
  static const Color borderStrong = Color(0xFFC5CEE0);
  static const Color inputBackground = Color(0xFFFFFFFF);
  static const Color chipActive = Color(0xFF101828); // Dark Ink Active Filter Chip

  // ===========================================================================
  // TIER 2: SEMANTIC TYPOGRAPHY (High-Contrast Outdoor Legibility)
  // ===========================================================================
  static const Color textPrimary = Color(0xFF101828); // Ink
  static const Color textSecondary = Color(0xFF4A566E); // Muted (Darker for sunlight)
  static const Color textMuted = Color(0xFF4A566E);
  static const Color tabText = Color(0xFF33405A); // Inactive Tab Text

  // ===========================================================================
  // TIER 3: STATUS TOKENS
  // ===========================================================================
  static const Color statusPending = Color(0xFFD97706);
  static const Color statusInProgress = Color(0xFF0284C7);
  static const Color statusCompleted = Color(0xFF059669);
  static const Color statusOverdue = Color(0xFFDC2626);
  static const Color statusSubmitted = Color(0xFF6366F1);

  // ===========================================================================
  // DARK MODE TOKENS (Preserved for Dark Theme Fallback)
  // ===========================================================================
  static const Color darkBackground = Color(0xFF07152B);
  static const Color darkSurface = Color(0xFF0F213D);
  static const Color darkCard = Color(0xFF162A4A);
  static const Color darkCardBorder = Color(0xFF233B61);
  static const Color darkInputBackground = Color(0xFF0B192E);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // ===========================================================================
  // LEGACY ALIASES (Zero Breaking Changes Across Existing Screens)
  // ===========================================================================
  static const Color lightBg = background;
  static const Color lightCanvas = Color(0xFFEEF2F6);
  static const Color lightSurface = surface;
  static const Color lightSurfaceSub = surfaceSubtle;
  static const Color lightBorder = cardBorder;

  static const Color lightTextMain = textPrimary;
  static const Color lightTextSub = textSecondary;
  static const Color lightTextMuted = textMuted;

  static const Color lightSuccess = emerald;
  static const Color lightSuccess50 = emeraldSoft;
  static const Color lightDanger = rose;
  static const Color lightDanger50 = roseSoft;
  static const Color lightWarning = amber;
  static const Color lightWarning50 = amberSoft;

  // Clean Solid Surface Replacements (No GPU-heavy Glass Blur)
  static const Color glassSurface = surface;
  static const Color glassSurfaceSub = surfaceSubtle;
  static const Color glassBorder = cardBorder;
  static const Color glassBorderSubtle = cardBorder;
}
