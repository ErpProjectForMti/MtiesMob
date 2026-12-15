import 'package:flutter/material.dart';

/// MTI Engineering Solutions — Official 3-Tier Light & Dark Design Token System
///
/// Light Mode: Swiss Industrial Minimalism (outdoor sunlight contrast, WCAG AA).
/// Dark Mode: Re-selected dark palette (NOT inverted) from the approved MTI
/// Dark Palette spec (#0E1320 canvas, #171E2F surface, #2A3550 card border,
/// #3A4766 outline, #F2F5FB text, #A9B4CC secondary, #1F4FD8 primary fill,
/// #8FB0FF primary text, #FF6B7A accent text, #5FD3A2 success, #F5B867 warning,
/// #FF8A96 danger).
class AppColors {
  /// Updated automatically by [MtiEngineeringApp] whenever ThemeMode or
  /// platform brightness changes.
  static bool isDark = false;

  // ===========================================================================
  // RAW LIGHT PALETTE CONSTANTS (Always-Light References)
  // ===========================================================================
  static const Color lightBackground = Color(0xFFF2F4F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSub = Color(0xFFF2F4F9);
  static const Color lightCardBorder = Color(0xFFD5DCE9);
  static const Color lightCardEdge = Color(0xFFE3E8F2);
  static const Color lightOutline = Color(0xFFC5CEE0);
  static const Color lightTextMain = Color(0xFF101828);
  static const Color lightTextSub = Color(0xFF4A566E);
  static const Color lightTextMuted = Color(0xFF4A566E);
  static const Color lightTabText = Color(0xFF33405A);
  static const Color lightPrimarySoft = Color(0xFFE4ECFF);
  static const Color lightSuccess = Color(0xFF0B6B4A);
  static const Color lightSuccess50 = Color(0xFFDDF4EA);
  static const Color lightWarning = Color(0xFF8A4B06);
  static const Color lightWarning50 = Color(0xFFFDEBD0);
  static const Color lightDanger = Color(0xFFA31B2B);
  static const Color lightDanger50 = Color(0xFFFFF5F6);
  static const Color lightBg = lightBackground;
  static const Color lightCanvas = Color(0xFFEEF2F6);
  static const Color lightBorder = lightCardBorder;

  // ===========================================================================
  // RAW DARK PALETTE CONSTANTS (Exact Approved Excel Dark Palette Spec)
  // ===========================================================================
  static const Color darkBackground = Color(0xFF0E1320); // Not pure black
  static const Color darkSurface = Color(0xFF171E2F); // Card surface
  static const Color darkSurfaceSub = Color(0xFF121829);
  static const Color darkCard = Color(0xFF171E2F);
  static const Color darkCardBorder = Color(0xFF2A3550); // Card separation border
  static const Color darkOutline = Color(0xFF3A4766); // Tabs & input borders
  static const Color darkInputBackground = Color(0xFF121829);
  static const Color darkTextPrimary = Color(0xFFF2F5FB); // Primary text
  static const Color darkTextSecondary = Color(0xFFA9B4CC); // Secondary text
  static const Color darkTextMuted = Color(0xFFA9B4CC);
  static const Color darkPrimaryFill = Color(0xFF1F4FD8); // Active buttons/tabs
  static const Color darkPrimaryText = Color(0xFF8FB0FF); // Lightened blue text
  static const Color darkPrimarySoft = Color(0x291F4FD8); // Translucent cobalt
  static const Color darkAccentText = Color(0xFFFF6B7A); // Lightened red text
  static const Color darkSuccessText = Color(0xFF5FD3A2); // Success text
  static const Color darkSuccessSoft = Color(0x245FD3A2);
  static const Color darkWarningText = Color(0xFFF5B867); // Warning text
  static const Color darkWarningSoft = Color(0x24F5B867);
  static const Color darkDangerText = Color(0xFFFF8A96); // Danger text
  static const Color darkDangerSoft = Color(0x2EFF6B7A); // Overdue dark red tint

  // ===========================================================================
  // TIER 1: BRAND & PRIMARY FILLS (Constant Across Both Themes)
  // Active buttons & tabs keep #1F4FD8 fill with white text in both modes.
  // ===========================================================================
  static const Color brandNavy = Color(0xFF101828);
  static const Color brandNavyElevated = Color(0xFF1D2939);
  static const Color brandCrimson = Color(0xFFD6283A);
  static const Color accent = Color(0xFFD6283A);
  static const Color accentDark = Color(0xFFB01F31);

  static const Color primary = Color(0xFF1F4FD8);
  static const Color primaryDark = Color(0xFF173EB0);
  static const Color royalBlue = Color(0xFF1F4FD8);
  static const Color royalBlueDark = Color(0xFF173EB0);
  static const Color secondary = Color(0xFF1F4FD8);
  static const Color teal = Color(0xFF0D9488);
  static const Color purple = Color(0xFF4F46E5);

  // ===========================================================================
  // TIER 2: DYNAMIC SEMANTIC TOKENS (Auto-Switch Light <-> Dark)
  // ===========================================================================
  static Color get primaryText => isDark ? darkPrimaryText : primary;
  static Color get primaryLight => isDark ? darkPrimarySoft : lightPrimarySoft;
  static Color get primarySoft => isDark ? darkPrimarySoft : lightPrimarySoft;
  static Color get royalBlue50 => isDark ? darkPrimarySoft : lightPrimarySoft;
  static Color get accentText => isDark ? darkAccentText : accent;

  static Color get neonBlue => isDark ? darkCardBorder : lightCardBorder;
  static Color get neonBlueSoft => isDark ? darkPrimarySoft : lightPrimarySoft;

  static Color get emerald => isDark ? darkSuccessText : lightSuccess;
  static Color get emeraldSoft => isDark ? darkSuccessSoft : lightSuccess50;
  static Color get amber => isDark ? darkWarningText : lightWarning;
  static Color get amberSoft => isDark ? darkWarningSoft : lightWarning50;
  static Color get rose => isDark ? darkDangerText : lightDanger;
  static Color get roseSoft => isDark ? darkDangerSoft : lightDanger50;

  static Color get background => isDark ? darkBackground : lightBackground;
  static Color get surface => isDark ? darkSurface : lightSurface;
  static Color get surfaceSubtle => isDark ? darkSurfaceSub : lightSurfaceSub;
  static Color get card => isDark ? darkCard : lightSurface;
  static Color get cardBorder => isDark ? darkCardBorder : lightCardBorder;
  static Color get cardEdge => isDark ? darkCardBorder : lightCardEdge;
  static Color get outline => isDark ? darkOutline : lightOutline;
  static Color get divider => isDark ? darkCardBorder : lightCardEdge;
  static Color get borderStrong => isDark ? darkOutline : lightOutline;
  static Color get inputBackground =>
      isDark ? darkInputBackground : lightSurface;
  static Color get chipActive => isDark ? darkPrimaryFill : brandNavy;

  static Color get textPrimary => isDark ? darkTextPrimary : lightTextMain;
  static Color get textSecondary => isDark ? darkTextSecondary : lightTextSub;
  static Color get textMuted => isDark ? darkTextMuted : lightTextMuted;
  static Color get tabText => isDark ? darkTextSecondary : lightTabText;

  // ===========================================================================
  // TIER 3: STATUS TOKENS
  // ===========================================================================
  static Color get statusPending => isDark ? darkWarningText : const Color(0xFFD97706);
  static Color get statusInProgress => isDark ? darkPrimaryText : const Color(0xFF0284C7);
  static Color get statusCompleted => isDark ? darkSuccessText : const Color(0xFF059669);
  static Color get statusOverdue => isDark ? darkDangerText : const Color(0xFFDC2626);
  static Color get statusSubmitted => isDark ? darkPrimaryText : const Color(0xFF6366F1);

  // Clean Solid Surface Aliases (No GPU-heavy Glass Blur)
  static Color get glassSurface => surface;
  static Color get glassSurfaceSub => surfaceSubtle;
  static Color get glassBorder => cardBorder;
  static Color get glassBorderSubtle => cardBorder;
}
