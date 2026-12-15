import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable enterprise Form text field component as specified in design.md (Section 6.3).
class AppTextField extends StatefulWidget {
  final String? label;
  final String? hint;
  final String? placeholder;
  final String? initialValue;
  final TextEditingController? controller;
  final bool isPassword;
  final bool isRequired;
  final TextInputType keyboardType;
  final IconData? prefixIcon;
  final Widget? prefixWidget;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onFieldSubmitted;
  final int maxLines;
  final bool enabled;
  final bool autofocus;
  final TextInputAction? textInputAction;

  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.placeholder,
    this.initialValue,
    this.controller,
    this.isPassword = false,
    this.isRequired = false,
    this.keyboardType = TextInputType.text,
    this.prefixIcon,
    this.prefixWidget,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.maxLines = 1,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscureText;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final inputTheme = theme.inputDecorationTheme;

    final effectiveHint = widget.placeholder ?? widget.hint;
    final hintColor = inputTheme.hintStyle?.color ?? colorScheme.onSurface.withValues(alpha: 0.5);

    final resolvedPrefix = widget.prefixWidget ??
        (widget.prefixIcon != null
            ? Icon(widget.prefixIcon, size: 18, color: hintColor)
            : null);


    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label != null) ...[
          Row(
            children: [
              Text(
                widget.label!.toUpperCase(),
                style: theme.textTheme.labelSmall ??
                    const TextStyle(
                      fontFamily: kFontFamily,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
              ),
              if (widget.isRequired)
                Text(
                  " *",
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: widget.controller,
          initialValue: widget.controller == null ? widget.initialValue : null,
          obscureText: widget.isPassword ? _obscureText : false,
          keyboardType: widget.keyboardType,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onFieldSubmitted: widget.onFieldSubmitted,
          style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13) ??
              TextStyle(fontFamily: kFontFamily, fontSize: 13, color: colorScheme.onSurface),
          decoration: InputDecoration(
            isDense: true,
            hintText: effectiveHint,
            hintStyle: inputTheme.hintStyle ?? TextStyle(fontFamily: kFontFamily, fontSize: 13, color: hintColor),
            prefixIcon: resolvedPrefix,
            suffixIcon: widget.isPassword
                ? IconButton(
                    icon: Icon(
                      _obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 18,
                      color: hintColor,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                  )
                : widget.suffixIcon,
            filled: inputTheme.filled,
            fillColor: inputTheme.fillColor,
            contentPadding: inputTheme.contentPadding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: inputTheme.enabledBorder ??
                OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: theme.extension<AppSemanticColors>()?.border ?? colorScheme.outline, width: 1),
                ),
            focusedBorder: inputTheme.focusedBorder ??
                OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                ),
            errorBorder: inputTheme.errorBorder ??
                OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: colorScheme.error, width: 1),
                ),
            focusedErrorBorder: inputTheme.focusedErrorBorder ??
                OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: colorScheme.error, width: 1.5),
                ),
          ),
        ),
      ],
    );
  }
}

