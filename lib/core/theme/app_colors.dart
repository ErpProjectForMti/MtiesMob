import 'package:flutter/material.dart';

/// MTI Engineering Solutions — Official 3-Tier Design Token System
/// Derived from MTI brand identity (Midnight Navy + Electric Cobalt + Crimson Accent)
/// and Swiss Industrial Minimalism for high-contrast field readability (WCAG AA >= 4.5:1).
class AppColors {
  // ===========================================================================
  // TIER 1: BRAND & PRIMARY TOKENS
  // ===========================================================================
  static const Color brandNavy = Color(0xFF07152B); // Hero headers, Login, Drawer
  static const Color brandNavyElevated = Color(0xFF0F213D);
  static const Color brandCrimson = Color(0xFFDC2626); // Controlled brand accent (<=5%)

  static const Color primary = Color(0xFF0284C7); // MTI Electric Cobalt Blue (Primary CTA)
  static const Color primaryDark = Color(0xFF0369A1);
  static const Color primaryLight = Color(0xFFE0F2FE);
  static const Color primarySoft = Color(0xFFF0F9FF);

  // Engineering Authority Blue Aliases (Backward Compatible)
  static const Color royalBlue = Color(0xFF0284C7);
  static const Color royalBlueDark = Color(0xFF0369A1);
  static const Color royalBlue50 = Color(0xFFE0F2FE);

  // Secondary & Semantic Accents
  static const Color neonBlue = Color(0xFF38BDF8); // Electric Neon Sky-Blue (Card Borders & Pill Accents)
  static const Color neonBlueSoft = Color(0xFFE0F2FE);
  static const Color secondary = Color(0xFF0EA5E9);
  static const Color teal = Color(0xFF0D9488);
  static const Color emerald = Color(0xFF059669); // Success / Checked-In / Approved
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color amber = Color(0xFFD97706); // Warning / Pending Review
  static const Color amberSoft = Color(0xFFFFFBEB);
  static const Color rose = Color(0xFFDC2626); // Danger / Rejected / Overdue
  static const Color roseSoft = Color(0xFFFEF2F2);
  static const Color purple = Color(0xFF6366F1);

  // ===========================================================================
  // TIER 2: SEMANTIC SURFACES & BORDERS (Crisp Swiss Light Mode + Neon Blue Borders)
  // ===========================================================================
  static const Color background = Color(0xFFF1F5F9); // Crisp Cool Slate Canvas (Makes White Cards Pop)
  static const Color surface = Color(0xFFFFFFFF); // Pure White Surface
  static const Color surfaceSubtle = Color(0xFFF0F9FF); // Subtle Sky Pill Fill
  static const Color card = Color(0xFFFFFFFF); // Flat Crisp White Card
  static const Color cardBorder = Color(0xFF38BDF8); // Electric Neon-Blue Card Outline
  static const Color divider = Color(0xFFE2E8F0); // Subtle Internal Divider
  static const Color borderStrong = Color(0xFF0EA5E9);
  static const Color inputBackground = Color(0xFFFFFFFF);

  // ===========================================================================
  // TIER 2: SEMANTIC TYPOGRAPHY (High-Contrast Outdoor Legibility)
  // ===========================================================================
  static const Color textPrimary = Color(0xFF0F172A); // Deep Slate Ink
  static const Color textSecondary = Color(0xFF475569); // Medium Slate
  static const Color textMuted = Color(0xFF64748B); // Muted Metadata (WCAG AA)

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
