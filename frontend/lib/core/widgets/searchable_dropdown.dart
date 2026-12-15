import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Reusable generic searchable dropdown component styled for Enterprise SaaS.
class SearchableDropdown<T> extends StatelessWidget {
  final String? label;
  final String? hint;
  final List<T> items;
  final T? selectedItem;
  final String Function(T item)? itemAsString;
  final void Function(T? selected)? onChanged;
  final String? Function(T?)? validator;
  final bool showSearchBox;
  final String searchHint;
  final bool enabled;

  const SearchableDropdown({
    super.key,
    this.label,
    this.hint,
    required this.items,
    this.selectedItem,
    this.itemAsString,
    this.onChanged,
    this.validator,
    this.showSearchBox = true,
    this.searchHint = 'Search...',
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final inputTheme = theme.inputDecorationTheme;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? colorScheme.outline;
    final hintColor = inputTheme.hintStyle?.color ?? colorScheme.onSurface.withValues(alpha: 0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!.toUpperCase(),
            style: theme.textTheme.labelSmall ??
                const TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 6),
        ],
        DropdownSearch<T>(
          items: items,
          selectedItem: selectedItem,
          itemAsString: itemAsString,
          onChanged: onChanged,
          validator: validator,
          enabled: enabled,
          popupProps: PopupProps.menu(
            showSearchBox: showSearchBox,
            searchFieldProps: TextFieldProps(
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13) ??
                  TextStyle(fontFamily: kFontFamily, fontSize: 13, color: colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: searchHint,
                hintStyle: TextStyle(fontFamily: kFontFamily, fontSize: 13, color: hintColor),
                prefixIcon: Icon(Icons.search, size: 18, color: hintColor),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(kRadius),
                  borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
                ),
              ),
            ),
            menuProps: MenuProps(
              borderRadius: BorderRadius.circular(kRadius),
              elevation: 4,
            ),
          ),
          dropdownDecoratorProps: DropDownDecoratorProps(
            baseStyle: theme.textTheme.bodyMedium?.copyWith(fontSize: 13) ??
                TextStyle(fontFamily: kFontFamily, fontSize: 13, color: colorScheme.onSurface),
            dropdownSearchDecoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(fontFamily: kFontFamily, fontSize: 13, color: hintColor),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              filled: inputTheme.filled,
              fillColor: inputTheme.fillColor,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kRadius),
                borderSide: BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kRadius),
                borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
