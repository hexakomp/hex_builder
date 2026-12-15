import 'package:flutter/material.dart';
import 'app_colors.dart';

export 'app_colors.dart';

/// Centralized Light & Dark theme definitions.
class AppTheme {
  AppTheme._();

  // ---- LIGHT ----
  static ThemeData get lightTheme => _build(
    brightness: Brightness.light,
    scaffoldBg: kLightBackground,
    surface:    kLightSurface,
    border:     kLightBorder,
    textMain:   kLightTextMain,
    textMuted:  kLightTextMuted,
    shadow:     kShadowColorLight,
  );

  // ---- DARK ----
  static ThemeData get darkTheme => _build(
    brightness: Brightness.dark,
    scaffoldBg: kDarkBackground,
    surface:    kDarkSurface,
    border:     kDarkBorder,
    textMain:   kDarkTextMain,
    textMuted:  kDarkTextMuted,
    shadow:     kShadowColorDark,
  );

  // ---- SHARED BUILDER ----
  static ThemeData _build({
    required Brightness brightness,
    required Color scaffoldBg,
    required Color surface,
    required Color border,
    required Color textMain,
    required Color textMuted,
    required Color shadow,
  }) {
    final base = brightness == Brightness.light
        ? ThemeData.light()
        : ThemeData.dark();

    return base.copyWith(
      brightness:             brightness,
      scaffoldBackgroundColor: scaffoldBg,
      primaryColor:           kPrimaryColor,
      shadowColor:            shadow,

      colorScheme: base.colorScheme.copyWith(
        primary:   kPrimaryColor,
        secondary: kPrimaryColor,
        surface:   surface,
        error:     kDangerColor,
        onPrimary: Colors.white,
        onSurface: textMain,
        shadow:    shadow,
      ),

      // AppBar for clean strip, no elevation tint
      appBarTheme: AppBarTheme(
        backgroundColor:  surface,
        foregroundColor:  textMain,
        elevation:        kAppBarElevation,
        shadowColor:      shadow,
        surfaceTintColor: Colors.transparent,
        centerTitle:      false,
        titleTextStyle: TextStyle(
          fontFamily:    kFontFamily,
          fontSize:      16,
          fontWeight:    FontWeight.w600,
          color:         textMain,
          letterSpacing: 0.1,
        ),
      ),

      // Cards for white surface, subtle border + shadow
      cardTheme: CardThemeData(
        color:            surface,
        elevation:        kCardElevation,
        shadowColor:      shadow,
        surfaceTintColor: Colors.transparent,
        margin:           EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusSm),
          side:         BorderSide(color: border),
        ),
      ),

      // Dividers
      dividerTheme: DividerThemeData(color: border, thickness: 1),

      // Typography
      textTheme: base.textTheme.apply(
        fontFamily:   kFontFamily,
        bodyColor:    textMain,
        displayColor: textMain,
      ).copyWith(
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textMain),
        titleLarge:    TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: textMain),
        titleMedium:   TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textMain),
        titleSmall:    TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textMain),
        bodyLarge:     TextStyle(fontSize: 15, color: textMain),
        bodyMedium:    TextStyle(fontSize: 14, color: textMain),
        bodySmall:     TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textMuted, letterSpacing: 0.5),
        labelSmall:    TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: textMuted, letterSpacing: 0.8),
      ),

      // Inputs for rounded with focus ring
      inputDecorationTheme: InputDecorationTheme(
        filled:         true,
        fillColor:      surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        hintStyle:      TextStyle(color: textMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRadius),
          borderSide:   BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRadius),
          borderSide:   BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(kRadius),
          borderSide:   const BorderSide(color: kPrimaryColor, width: 1.5),
        ),
      ),

      // Primary action buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          elevation:       0,
          shadowColor:     Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadius),
          ),
          textStyle: const TextStyle(
            fontFamily: kFontFamily, fontWeight: FontWeight.w600,
            fontSize: 13, letterSpacing: 0.2,
          ),
        ),
      ),

      // Outlined / secondary buttons
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: kPrimaryColor,
          side:            const BorderSide(color: kPrimaryColor),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
          textStyle: const TextStyle(
            fontFamily: kFontFamily, fontWeight: FontWeight.w600, fontSize: 13,
          ),
        ),
      ),

      // Text buttons
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: kPrimaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadius)),
          textStyle: const TextStyle(
            fontFamily: kFontFamily, fontWeight: FontWeight.w500, fontSize: 13,
          ),
        ),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFDCFCE7),
        labelStyle: const TextStyle(
          color: Color(0xFF166534), fontSize: 11, fontWeight: FontWeight.w600,
        ),
        side:    BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape:   RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      // Data table
      dataTableTheme: DataTableThemeData(
        headingRowColor:  WidgetStateProperty.all(scaffoldBg),
        headingTextStyle: TextStyle(
          fontFamily: kFontFamily, fontWeight: FontWeight.w600,
          color: textMuted, fontSize: 11, letterSpacing: 0.5,
        ),
        dataRowColor:  WidgetStateProperty.all(surface),
        dataTextStyle: TextStyle(fontFamily: kFontFamily, color: textMain, fontSize: 13),
        dividerThickness: 1,
        horizontalMargin: 16,
        columnSpacing:    24,
      ),

      iconTheme: IconThemeData(color: textMuted, size: 18),

      // Semantic color extension
      extensions: [
        AppSemanticColors(
          success:             kSuccessColor,
          danger:              kDangerColor,
          warning:             kWarningColor,
          sidebarBackground:   kSidebarDark,
          sidebarActiveTile:   kSidebarDarkAlt,
          sidebarBorderAccent: kSidebarBorderAccent,
          sidebarText:         kSidebarText,
          sidebarTextActive:   kSidebarTextActive,
          sidebarMuted:        kSidebarMuted,
          logoBadgeBg:         kLogoBadgeBg,
          logoBadgeText:       kLogoBadgeText,
          badgeBlueBg:         kBadgeBlue,
          badgeBlueFg:         kBadgeBlueFg,
          badgeGreenBg:        kBadgeGreen,
          badgeGreenFg:        kBadgeGreenFg,
          badgeRedBg:          kBadgeRed,
          badgeRedFg:          kBadgeRedFg,
          badgeAmberBg:        kBadgeAmber,
          badgeAmberFg:        kBadgeAmberFg,
          surface:             surface,
          border:              border,
          textMuted:           textMuted,
        ),
      ],
    );
  }
}
