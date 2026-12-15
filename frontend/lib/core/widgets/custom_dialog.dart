import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Reusable enterprise dialog wrapper providing success, error, warning, and confirmation alerts.
class CustomDialog {
  CustomDialog._();

  static void showSuccess({
    required BuildContext context,
    required String title,
    required String message,
    VoidCallback? onOk,
    VoidCallback? onConfirm,
  }) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();
    final successColor = semantic?.success ?? kSuccessColor;
    final dialogTheme = theme.dialogTheme;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: dialogTheme.shape ??
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
              side: BorderSide(color: semantic?.border ?? theme.colorScheme.outline, width: 1),
            ),
        backgroundColor: dialogTheme.backgroundColor ?? theme.cardTheme.color,
        elevation: dialogTheme.elevation ?? 0,
        icon: Icon(Icons.check_circle_outline, color: successColor, size: 40),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: dialogTheme.titleTextStyle ?? theme.textTheme.titleMedium?.copyWith(fontSize: 16),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: dialogTheme.contentTextStyle ?? theme.textTheme.bodyMedium,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          AppButton(
            label: 'OK',
            width: 100,
            onPressed: () {
              Navigator.of(ctx).pop();
              (onConfirm ?? onOk)?.call();
            },
          ),
        ],
      ),
    );
  }

  static void showError({
    required BuildContext context,
    required String title,
    required String message,
    VoidCallback? onOk,
    VoidCallback? onConfirm,
  }) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();
    final dangerColor = semantic?.danger ?? kDangerColor;
    final dialogTheme = theme.dialogTheme;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: dialogTheme.shape ??
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
              side: BorderSide(color: semantic?.border ?? theme.colorScheme.outline, width: 1),
            ),
        backgroundColor: dialogTheme.backgroundColor ?? theme.cardTheme.color,
        elevation: dialogTheme.elevation ?? 0,
        icon: Icon(Icons.error_outline, color: dangerColor, size: 40),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: (dialogTheme.titleTextStyle ?? theme.textTheme.titleMedium)?.copyWith(
            fontSize: 16,
            color: dangerColor,
          ),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: dialogTheme.contentTextStyle ?? theme.textTheme.bodyMedium,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          AppButton(
            label: 'OK',
            variant: AppButtonVariant.danger,
            width: 100,
            onPressed: () {
              Navigator.of(ctx).pop();
              (onConfirm ?? onOk)?.call();
            },
          ),
        ],
      ),
    );
  }

  static void showWarning({
    required BuildContext context,
    required String title,
    required String message,
    VoidCallback? onOk,
    VoidCallback? onConfirm,
  }) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();
    final warningColor = semantic?.warning ?? kWarningColor;
    final dialogTheme = theme.dialogTheme;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: dialogTheme.shape ??
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
              side: BorderSide(color: semantic?.border ?? theme.colorScheme.outline, width: 1),
            ),
        backgroundColor: dialogTheme.backgroundColor ?? theme.cardTheme.color,
        elevation: dialogTheme.elevation ?? 0,
        icon: Icon(Icons.warning_amber_outlined, color: warningColor, size: 40),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: dialogTheme.titleTextStyle ?? theme.textTheme.titleMedium?.copyWith(fontSize: 16),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: dialogTheme.contentTextStyle ?? theme.textTheme.bodyMedium,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          AppButton(
            label: 'OK',
            width: 100,
            onPressed: () {
              Navigator.of(ctx).pop();
              (onConfirm ?? onOk)?.call();
            },
          ),
        ],
      ),
    );
  }

  static void showConfirmation({
    required BuildContext context,
    required String title,
    required String message,
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
  }) {
    final theme = Theme.of(context);
    final semantic = theme.extension<AppSemanticColors>();
    final dialogTheme = theme.dialogTheme;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: dialogTheme.shape ??
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadius),
              side: BorderSide(color: semantic?.border ?? theme.colorScheme.outline, width: 1),
            ),
        backgroundColor: dialogTheme.backgroundColor ?? theme.cardTheme.color,
        elevation: dialogTheme.elevation ?? 0,
        icon: Icon(Icons.help_outline, color: theme.colorScheme.primary, size: 40),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: dialogTheme.titleTextStyle ?? theme.textTheme.titleMedium?.copyWith(fontSize: 16),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: dialogTheme.contentTextStyle ?? theme.textTheme.bodyMedium,
        ),
        actionsAlignment: MainAxisAlignment.end,
        actions: [
          AppButton(
            label: cancelLabel,
            isSecondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              onCancel?.call();
            },
          ),
          const SizedBox(width: 8),
          AppButton(
            label: confirmLabel,
            onPressed: () {
              Navigator.of(ctx).pop();
              onConfirm();
            },
          ),
        ],
      ),
    );
  }
}

