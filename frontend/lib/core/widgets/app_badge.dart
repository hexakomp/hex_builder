import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppBadgeVariant { success, warning, danger, info, neutral }

/// Enterprise SaaS Status Chip / Badge matching the theme.
class AppBadge extends StatelessWidget {
  final String text;
  final AppBadgeVariant variant;

  const AppBadge({
    super.key,
    required this.text,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();

    Color bg;
    Color border;
    Color fg;

    switch (variant) {
      case AppBadgeVariant.success:
        bg = semantic?.badgeGreenBg ?? kBadgeGreen;
        border = (semantic?.badgeGreenFg ?? kBadgeGreenFg).withValues(alpha: 0.3);
        fg = semantic?.badgeGreenFg ?? kBadgeGreenFg;
        break;
      case AppBadgeVariant.warning:
        bg = semantic?.badgeAmberBg ?? kBadgeAmber;
        border = (semantic?.badgeAmberFg ?? kBadgeAmberFg).withValues(alpha: 0.3);
        fg = semantic?.badgeAmberFg ?? kBadgeAmberFg;
        break;
      case AppBadgeVariant.danger:
        bg = semantic?.badgeRedBg ?? kBadgeRed;
        border = (semantic?.badgeRedFg ?? kBadgeRedFg).withValues(alpha: 0.3);
        fg = semantic?.badgeRedFg ?? kBadgeRedFg;
        break;
      case AppBadgeVariant.info:
        bg = semantic?.badgeBlueBg ?? kBadgeBlue;
        border = (semantic?.badgeBlueFg ?? kBadgeBlueFg).withValues(alpha: 0.3);
        fg = semantic?.badgeBlueFg ?? kBadgeBlueFg;
        break;
      case AppBadgeVariant.neutral:
        bg = theme.brightness == Brightness.dark
            ? const Color(0xFF1E293B)
            : const Color(0xFFF1F5F9);
        border = semantic?.border ?? (theme.brightness == Brightness.dark ? kDarkBorder : kLightBorder);
        fg = semantic?.textMuted ?? (theme.brightness == Brightness.dark ? kDarkTextMuted : kLightTextMuted);
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: kFontFamily,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}


