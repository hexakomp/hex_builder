import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

/// Reusable generic ListView widget with search, filter, refresh, pagination, and empty/error handling.
class AppListView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext context, T item, int index) itemBuilder;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onRetry;
  final bool showSearch;
  final String searchHint;
  final void Function(String query)? onSearch;
  final List<String>? filterOptions;
  final String? selectedFilter;
  final void Function(String? filter)? onFilterChanged;
  final Widget? header;
  final Widget? emptyWidget;
  final String emptyMessage;
  final VoidCallback? onEmptyAction;
  final String? emptyActionLabel;
  final bool hasMore;
  final VoidCallback? onLoadMore;
  final EdgeInsets padding;

  const AppListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.isLoading = false,
    this.errorMessage,
    this.onRefresh,
    this.onRetry,
    this.showSearch = false,
    this.searchHint = 'Search...',
    this.onSearch,
    this.filterOptions,
    this.selectedFilter,
    this.onFilterChanged,
    this.header,
    this.emptyWidget,
    this.emptyMessage = 'No items found.',
    this.onEmptyAction,
    this.emptyActionLabel,
    this.hasMore = false,
    this.onLoadMore,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<AppListView<T>> createState() => _AppListViewState<T>();
}

class _AppListViewState<T> extends State<AppListView<T>> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (widget.hasMore && widget.onLoadMore != null && !widget.isLoading) {
        widget.onLoadMore!();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hintColor = theme.inputDecorationTheme.hintStyle?.color ?? colorScheme.onSurface.withValues(alpha: 0.5);

    // Search and filter headers
    Widget? topControls;
    if (widget.showSearch || widget.filterOptions != null || widget.header != null) {
      topControls = Container(
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? colorScheme.surface,
          border: Border(
            bottom: BorderSide(color: colorScheme.outline, width: 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.header != null) widget.header!,
            if (widget.showSearch) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13) ??
                      TextStyle(fontSize: 13, color: colorScheme.onSurface),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    hintStyle: TextStyle(fontSize: 13, color: hintColor),
                    prefixIcon: Icon(Icons.search, size: 18, color: hintColor),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, size: 16, color: hintColor),
                            onPressed: () {
                              _searchController.clear();
                              widget.onSearch?.call('');
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    setState(() {});
                    widget.onSearch?.call(val);
                  },
                ),
              ),
            ],
            if (widget.filterOptions != null && widget.filterOptions!.isNotEmpty) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: widget.filterOptions!.map((filter) {
                    final isSelected = widget.selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () {
                          widget.onFilterChanged?.call(isSelected ? null : filter);
                        },
                        borderRadius: BorderRadius.circular(kRadius),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primary.withValues(alpha: 0.12)
                                : theme.cardTheme.color,
                            borderRadius: BorderRadius.circular(kRadius),
                            border: Border.all(
                              color: isSelected ? colorScheme.primary : (theme.extension<AppSemanticColors>()?.border ?? colorScheme.outline),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
        ),
      );
    }

    // Main content
    Widget body;
    if (widget.isLoading && widget.items.isEmpty) {
      body = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (widget.errorMessage != null && widget.items.isEmpty) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 44, color: colorScheme.error),
              const SizedBox(height: 12),
              Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium ?? const TextStyle(fontFamily: kFontFamily, fontSize: 14),
              ),
              if (widget.onRetry != null) ...[
                const SizedBox(height: 16),
                AppButton(
                  label: 'Retry',
                  width: 120,
                  onPressed: widget.onRetry,
                ),
              ],
            ],
          ),
        ),
      );
    } else if (widget.items.isEmpty) {
      body = widget.emptyWidget ??
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.inbox_outlined, size: 48, color: hintColor),
                  const SizedBox(height: 12),
                  Text(
                    widget.emptyMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: hintColor,
                      fontWeight: FontWeight.w500,
                    ) ?? TextStyle(fontFamily: kFontFamily, fontSize: 14, color: hintColor),
                  ),
                  if (widget.onEmptyAction != null && widget.emptyActionLabel != null) ...[
                    const SizedBox(height: 16),
                    AppButton(
                      label: widget.emptyActionLabel!,
                      width: 180,
                      onPressed: widget.onEmptyAction,
                    ),
                  ],
                ],
              ),
            ),
          );
    } else {
      Widget list = ListView.builder(
        controller: _scrollController,
        padding: widget.padding,
        itemCount: widget.items.length + (widget.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < widget.items.length) {
            return widget.itemBuilder(context, widget.items[index], index);
          }
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      );

      if (widget.onRefresh != null) {
        list = RefreshIndicator(
          onRefresh: widget.onRefresh!,
          child: list,
        );
      }
      body = list;
    }

    return Column(
      children: [
        if (topControls != null) topControls,
        Expanded(child: body),
      ],
    );
  }
}

