import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, outline, danger, text }

/// Reusable enterprise button component as specified in design.md (Section 6.4).
class AppButton extends StatelessWidget {
  final String? label;
  final String? text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final bool isSecondary;
  final IconData? icon;
  final double? width;
  final double? height;
  final double borderRadius;

  const AppButton({
    super.key,
    this.label,
    this.text,
    this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
    this.isSecondary = false,
    this.icon,
    this.width,
    this.height,
    this.borderRadius = kRadius,
  });

  String get effectiveLabel => label ?? text ?? '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final effectiveVariant = isSecondary ? AppButtonVariant.secondary : variant;

    Color bgColor;
    Color fgColor;
    BorderSide borderSide = BorderSide.none;

    switch (effectiveVariant) {
      case AppButtonVariant.primary:
        bgColor = colorScheme.primary;
        fgColor = colorScheme.onPrimary;
        break;
      case AppButtonVariant.secondary:
        bgColor = theme.cardTheme.color ?? colorScheme.surface;
        fgColor = theme.textTheme.bodyMedium?.color ?? colorScheme.onSurface;
        borderSide = BorderSide(
          color: colorScheme.outline,
          width: 1,
        );
        break;
      case AppButtonVariant.outline:
        bgColor = Colors.transparent;
        fgColor = colorScheme.primary;
        borderSide = BorderSide(
          color: colorScheme.primary,
          width: 1,
        );
        break;
      case AppButtonVariant.danger:
        bgColor = colorScheme.error;
        fgColor = colorScheme.onError;
        break;
      case AppButtonVariant.text:
        bgColor = Colors.transparent;
        fgColor = colorScheme.primary;
        break;
    }


    final buttonStyle = ElevatedButton.styleFrom(
      elevation: 0,
      backgroundColor: bgColor,
      foregroundColor: fgColor,
      disabledBackgroundColor: colorScheme.outline.withValues(alpha: 0.3),
      disabledForegroundColor: theme.textTheme.bodySmall?.color ?? colorScheme.onSurface.withValues(alpha: 0.38),
      side: borderSide,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.0,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          )
        else ...[
          if (icon != null) ...[
            Icon(icon, size: 15, color: fgColor),
            const SizedBox(width: 6),
          ],
          Text(
            effectiveLabel,
            style: (theme.textTheme.labelLarge ?? theme.textTheme.bodyMedium ?? const TextStyle()).copyWith(
              fontFamily: kFontFamily,
              fontWeight: FontWeight.w600,
              fontSize: 12,
              color: fgColor,
            ),
          ),
        ],
      ],
    );

    final buttonWidget = ElevatedButton(
      style: buttonStyle,
      onPressed: isLoading ? null : onPressed,
      child: content,
    );

    if (width != null || height != null) {
      return SizedBox(
        width: width,
        height: height,
        child: buttonWidget,
      );
    }

    return buttonWidget;
  }
}

