import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// KPI Stat Card component matching the Hexbase-Tally design.
class AppMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color valueColor;
  final IconData? icon;

  const AppMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = theme.extension<AppSemanticColors>();
    final cardColor = theme.cardTheme.color ?? colorScheme.surface;
    final textMuted = semantic?.textMuted ?? (theme.brightness == Brightness.dark ? kDarkTextMuted : kLightTextMuted);
    final border = semantic?.border ?? (theme.brightness == Brightness.dark ? kDarkBorder : kLightBorder);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(color: textMuted) ??
                    TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: textMuted,
                      letterSpacing: 0.6,
                    ),
              ),
              if (icon != null)
                Icon(icon, size: 16, color: valueColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: kFontFamily,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: valueColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(color: textMuted) ??
                TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: textMuted,
                ),
          ),
        ],
      ),
    );
  }
}


