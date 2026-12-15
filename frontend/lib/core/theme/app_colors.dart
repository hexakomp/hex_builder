import 'package:flutter/material.dart';

// ---------------------------------------------------------------
// 1. BRAND & SEMANTIC PALETTE
// ---------------------------------------------------------------
const Color kPrimaryColor   = Color(0xFF2F6FED); // blue accent for buttons, links, active
const Color kSuccessColor   = Color(0xFF16A34A); // green for paid / positive
const Color kDangerColor    = Color(0xFFDC2626); // red   for outstanding / negative
const Color kWarningColor   = Color(0xFFF59E0B); // amber for warnings

// Sidebar (always dark regardless of app theme mode)
const Color kSidebarDark         = Color(0xFF0F172A); // deep navy
const Color kSidebarDarkAlt      = Color(0x1A2563EB); // active tile for bg-blue-600/10
const Color kSidebarBorderAccent = Color(0xFF3B82F6); // active tile border for border-blue-500
const Color kSidebarText         = Color(0xFFCBD5E1); // muted white
const Color kSidebarTextActive   = Color(0xFF60A5FA); // active text for text-blue-400
const Color kSidebarMuted        = Color(0xFF64748B); // section label / sub-text
const Color kSidebarBorderDark   = Color(0xFF1E293B); // sidebar panel border

// Logo badge colors
const Color kLogoBadgeBg   = Color(0xFF2F6FED);
const Color kLogoBadgeText = Color(0xFFFFFFFF);

// ---------------------------------------------------------------
// 2. SHARED DESIGN TOKENS
// ---------------------------------------------------------------
const double kRadiusSm = 4.0;   // small radius (tags, chips)
const double kRadius   = 8.0;   // standard radius (buttons, inputs, cards)
const double kRadiusLg = 16.0;  // large radius (modals, sheets)
const double kRadiusXl = 24.0;  // extra large radius (overlays)
const String kFontFamily = 'Roboto';

const double kCardElevation   = 2.0;
const double kAppBarElevation = 1.0;

const Color kShadowColorLight = Color(0x14000000);
const Color kShadowColorDark  = Color(0x55000000);

// ---------------------------------------------------------------
// 3. LIGHT MODE SURFACES
// ---------------------------------------------------------------
const Color kLightBackground = Color(0xFFF1F5F9); // slate-100
const Color kLightSurface    = Color(0xFFFFFFFF); // pure white cards
const Color kLightBorder     = Color(0xFFE2E8F0); // slate-200
const Color kLightTextMain   = Color(0xFF1E293B); // slate-800
const Color kLightTextMuted  = Color(0xFF64748B); // slate-500

// ---------------------------------------------------------------
// 4. DARK MODE SURFACES
// ---------------------------------------------------------------
const Color kDarkBackground = Color(0xFF0B1120);
const Color kDarkSurface    = Color(0xFF141B2D);
const Color kDarkBorder     = Color(0xFF1E2C45);
const Color kDarkTextMain   = Color(0xFFE2E8F0); // slate-200
const Color kDarkTextMuted  = Color(0xFF94A3B8); // slate-400

// ---------------------------------------------------------------
// 5. STAT-CARD ICON BADGE COLORS
// ---------------------------------------------------------------
const Color kBadgeBlue    = Color(0xFFDBEAFE); // blue-100 bg
const Color kBadgeBlueFg  = Color(0xFF2F6FED); // blue icon
const Color kBadgeGreen   = Color(0xFFDCFCE7); // green-100 bg
const Color kBadgeGreenFg = Color(0xFF16A34A); // green icon
const Color kBadgeRed     = Color(0xFFFEE2E2); // red-100 bg
const Color kBadgeRedFg   = Color(0xFFDC2626); // red icon
const Color kBadgeAmber   = Color(0xFFFEF3C7); // amber-100 bg
const Color kBadgeAmberFg = Color(0xFFD97706); // amber icon

// ---------------------------------------------------------------
// 6. SEMANTIC COLOR EXTENSION
//    Access with: Theme.of(context).extension<AppSemanticColors>()!
// ---------------------------------------------------------------
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color success;
  final Color danger;
  final Color warning;
  // Sidebar
  final Color sidebarBackground;
  final Color sidebarActiveTile;
  final Color sidebarBorderAccent;
  final Color sidebarText;
  final Color sidebarTextActive;
  final Color sidebarMuted;
  // Logo badge
  final Color logoBadgeBg;
  final Color logoBadgeText;
  // Stat-card icon badges
  final Color badgeBlueBg;
  final Color badgeBlueFg;
  final Color badgeGreenBg;
  final Color badgeGreenFg;
  final Color badgeRedBg;
  final Color badgeRedFg;
  final Color badgeAmberBg;
  final Color badgeAmberFg;
  // Theme-aware surfaces
  final Color surface;
  final Color border;
  final Color textMuted;

  const AppSemanticColors({
    required this.success,
    required this.danger,
    required this.warning,
    required this.sidebarBackground,
    required this.sidebarActiveTile,
    required this.sidebarBorderAccent,
    required this.sidebarText,
    required this.sidebarTextActive,
    required this.sidebarMuted,
    required this.logoBadgeBg,
    required this.logoBadgeText,
    required this.badgeBlueBg,
    required this.badgeBlueFg,
    required this.badgeGreenBg,
    required this.badgeGreenFg,
    required this.badgeRedBg,
    required this.badgeRedFg,
    required this.badgeAmberBg,
    required this.badgeAmberFg,
    required this.surface,
    required this.border,
    required this.textMuted,
  });

  @override
  AppSemanticColors copyWith({
    Color? success, Color? danger, Color? warning,
    Color? sidebarBackground, Color? sidebarActiveTile,
    Color? sidebarBorderAccent, Color? sidebarText,
    Color? sidebarTextActive, Color? sidebarMuted,
    Color? logoBadgeBg, Color? logoBadgeText,
    Color? badgeBlueBg, Color? badgeBlueFg,
    Color? badgeGreenBg, Color? badgeGreenFg,
    Color? badgeRedBg, Color? badgeRedFg,
    Color? badgeAmberBg, Color? badgeAmberFg,
    Color? surface, Color? border, Color? textMuted,
  }) {
    return AppSemanticColors(
      success:             success             ?? this.success,
      danger:              danger              ?? this.danger,
      warning:             warning             ?? this.warning,
      sidebarBackground:   sidebarBackground   ?? this.sidebarBackground,
      sidebarActiveTile:   sidebarActiveTile   ?? this.sidebarActiveTile,
      sidebarBorderAccent: sidebarBorderAccent ?? this.sidebarBorderAccent,
      sidebarText:         sidebarText         ?? this.sidebarText,
      sidebarTextActive:   sidebarTextActive   ?? this.sidebarTextActive,
      sidebarMuted:        sidebarMuted        ?? this.sidebarMuted,
      logoBadgeBg:         logoBadgeBg         ?? this.logoBadgeBg,
      logoBadgeText:       logoBadgeText       ?? this.logoBadgeText,
      badgeBlueBg:         badgeBlueBg         ?? this.badgeBlueBg,
      badgeBlueFg:         badgeBlueFg         ?? this.badgeBlueFg,
      badgeGreenBg:        badgeGreenBg        ?? this.badgeGreenBg,
      badgeGreenFg:        badgeGreenFg        ?? this.badgeGreenFg,
      badgeRedBg:          badgeRedBg          ?? this.badgeRedBg,
      badgeRedFg:          badgeRedFg          ?? this.badgeRedFg,
      badgeAmberBg:        badgeAmberBg        ?? this.badgeAmberBg,
      badgeAmberFg:        badgeAmberFg        ?? this.badgeAmberFg,
      surface:             surface             ?? this.surface,
      border:              border              ?? this.border,
      textMuted:           textMuted           ?? this.textMuted,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success:             Color.lerp(success,             other.success,             t)!,
      danger:              Color.lerp(danger,              other.danger,              t)!,
      warning:             Color.lerp(warning,             other.warning,             t)!,
      sidebarBackground:   Color.lerp(sidebarBackground,   other.sidebarBackground,   t)!,
      sidebarActiveTile:   Color.lerp(sidebarActiveTile,   other.sidebarActiveTile,   t)!,
      sidebarBorderAccent: Color.lerp(sidebarBorderAccent, other.sidebarBorderAccent, t)!,
      sidebarText:         Color.lerp(sidebarText,         other.sidebarText,         t)!,
      sidebarTextActive:   Color.lerp(sidebarTextActive,   other.sidebarTextActive,   t)!,
      sidebarMuted:        Color.lerp(sidebarMuted,        other.sidebarMuted,        t)!,
      logoBadgeBg:         Color.lerp(logoBadgeBg,         other.logoBadgeBg,         t)!,
      logoBadgeText:       Color.lerp(logoBadgeText,       other.logoBadgeText,       t)!,
      badgeBlueBg:         Color.lerp(badgeBlueBg,         other.badgeBlueBg,         t)!,
      badgeBlueFg:         Color.lerp(badgeBlueFg,         other.badgeBlueFg,         t)!,
      badgeGreenBg:        Color.lerp(badgeGreenBg,        other.badgeGreenBg,        t)!,
      badgeGreenFg:        Color.lerp(badgeGreenFg,        other.badgeGreenFg,        t)!,
      badgeRedBg:          Color.lerp(badgeRedBg,          other.badgeRedBg,          t)!,
      badgeRedFg:          Color.lerp(badgeRedFg,          other.badgeRedFg,          t)!,
      badgeAmberBg:        Color.lerp(badgeAmberBg,        other.badgeAmberBg,        t)!,
      badgeAmberFg:        Color.lerp(badgeAmberFg,        other.badgeAmberFg,        t)!,
      surface:             Color.lerp(surface,             other.surface,             t)!,
      border:              Color.lerp(border,              other.border,              t)!,
      textMuted:           Color.lerp(textMuted,           other.textMuted,           t)!,
    );
  }
}
