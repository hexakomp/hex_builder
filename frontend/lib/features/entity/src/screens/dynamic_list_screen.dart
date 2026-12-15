import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_list_view.dart';
import 'package:hex_erp/features/metadata/metadata.dart';
import '../dynamic_entity_provider.dart';
import '../models/dynamic_record.dart';

/// Metadata-driven list screen for /app/:entity.
/// Renders a DataTable on desktop/web (>= 800px) and AppListView cards on mobile (< 800px).
class DynamicListScreen extends ConsumerStatefulWidget {
  final String entityCode;

  const DynamicListScreen({
    super.key,
    required this.entityCode,
  });

  @override
  ConsumerState<DynamicListScreen> createState() => _DynamicListScreenState();
}

class _DynamicListScreenState extends ConsumerState<DynamicListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  AppBadgeVariant _badgeVariantForValue(String value) {
    final v = value.toLowerCase();
    if (v == 'paid' || v == 'resolved' || v == 'active') {
      return AppBadgeVariant.success;
    }
    if (v == 'unpaid' || v == 'in progress' || v == 'medium') {
      return AppBadgeVariant.warning;
    }
    if (v == 'high' || v == 'overdue' || v == 'rejected') {
      return AppBadgeVariant.danger;
    }
    if (v == 'open' || v == 'draft') {
      return AppBadgeVariant.info;
    }
    return AppBadgeVariant.neutral;
  }

  String _formatCellValue(dynamic val, FieldSchema? field) {
    if (val == null) return '—';
    if (field?.fieldType == 'currency') {
      return '₹$val';
    }
    return val.toString();
  }

  Future<void> _confirmDelete(DynamicRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.entityCode} #${record.id}?'),
        content: const Text(
          'This record will be removed from active views.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref
          .read(dynamicRecordsProvider(widget.entityCode).notifier)
          .deleteRecord(record.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Record deleted.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete record: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    final viewAsync = ref.watch(
      viewConfigProvider((entityCode: widget.entityCode, viewType: 'list')),
    );
    final kanbanAsync = ref.watch(
      viewConfigProvider((entityCode: widget.entityCode, viewType: 'kanban')),
    );
    final recordsAsync = ref.watch(dynamicRecordsProvider(widget.entityCode));

    final hasKanban = kanbanAsync.hasValue;
    final entityLabel = ref
            .watch(bootstrapProvider)
            .valueOrNull
            ?.entities
            .where((e) => e.code == widget.entityCode)
            .map((e) => e.label)
            .firstOrNull ??
        (widget.entityCode[0].toUpperCase() + widget.entityCode.substring(1));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header bar
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entityLabel,
                    style: theme.textTheme.headlineSmall ??
                        TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                  ),
                  Text(
                    'Metadata-driven list view',
                    style: theme.textTheme.bodySmall?.copyWith(color: textMuted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasKanban) ...[
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'list',
                          icon: Icon(Icons.table_rows_outlined, size: 16),
                          label: Text('List'),
                        ),
                        ButtonSegment(
                          value: 'kanban',
                          icon: Icon(Icons.view_kanban_outlined, size: 16),
                          label: Text('Kanban'),
                        ),
                      ],
                      selected: const {'list'},
                      onSelectionChanged: (sel) {
                        if (sel.contains('kanban')) {
                          context.go('/app/${widget.entityCode}/kanban');
                        }
                      },
                    ),
                    const SizedBox(width: 12),
                  ],
                  AppButton(
                    label: '+ New',
                    icon: Icons.add,
                    onPressed: () =>
                        context.go('/app/${widget.entityCode}/new'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Search bar
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (q) => ref
                      .read(dynamicRecordsProvider(widget.entityCode).notifier)
                      .load(search: q),
                  decoration: InputDecoration(
                    hintText: 'Search $entityLabel...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(dynamicRecordsProvider(
                                          widget.entityCode)
                                      .notifier)
                                  .load(search: '');
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.outlined(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref
                    .read(dynamicRecordsProvider(widget.entityCode).notifier)
                    .load(search: _searchController.text),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Content area
          Expanded(
            child: viewAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Error loading view: $err'),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Retry',
                      onPressed: () => ref.invalidate(
                        viewConfigProvider((
                          entityCode: widget.entityCode,
                          viewType: 'list',
                        )),
                      ),
                    ),
                  ],
                ),
              ),
              data: (viewConfig) {
                final fieldMap = {
                  for (final f in viewConfig.fields) f.key: f,
                };
                final rawCols = viewConfig.configJson['columns'];
                final columnKeys = rawCols is List && rawCols.isNotEmpty
                    ? rawCols.map((e) => e.toString()).toList()
                    : viewConfig.fields.map((f) => f.key).toList();

                return recordsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Error loading records: $err'),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Retry',
                          onPressed: () => ref
                              .read(dynamicRecordsProvider(widget.entityCode)
                                  .notifier)
                              .load(),
                        ),
                      ],
                    ),
                  ),
                  data: (records) {
                    if (records.isEmpty) {
                      return Center(
                        child: Text(
                          'No $entityLabel records found.',
                          style: TextStyle(color: textMuted),
                        ),
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 800) {
                          return _buildDesktopTable(
                            context,
                            border,
                            columnKeys,
                            fieldMap,
                            records,
                          );
                        }
                        return _buildMobileList(
                          context,
                          border,
                          textMuted,
                          columnKeys,
                          fieldMap,
                          records,
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(
    BuildContext context,
    Color border,
    List<String> columnKeys,
    Map<String, FieldSchema> fieldMap,
    List<DynamicRecord> records,
  ) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: border),
      ),
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            showCheckboxColumn: false,
            columns: [
              for (final key in columnKeys)
                DataColumn(
                  label: Text(
                    fieldMap[key]?.label ?? key.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              const DataColumn(
                label: Text(
                  'ACTIONS',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
            rows: [
              for (final record in records)
                DataRow(
                  onSelectChanged: (_) => context.go(
                    '/app/${widget.entityCode}/${record.id}',
                    extra: {'record': record},
                  ),
                  cells: [
                    for (final key in columnKeys)
                      DataCell(
                        (key == 'status' || key == 'priority')
                            ? AppBadge(
                                text: record.data[key]?.toString() ?? '—',
                                variant: _badgeVariantForValue(
                                  record.data[key]?.toString() ?? '',
                                ),
                              )
                            : Text(
                                _formatCellValue(
                                  record.data[key],
                                  fieldMap[key],
                                ),
                              ),
                      ),
                    DataCell(
                      IconButton(
                        tooltip: 'Delete record',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: theme.colorScheme.error,
                        ),
                        onPressed: () => _confirmDelete(record),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList(
    BuildContext context,
    Color border,
    Color textMuted,
    List<String> columnKeys,
    Map<String, FieldSchema> fieldMap,
    List<DynamicRecord> records,
  ) {
    final theme = Theme.of(context);
    return AppListView<DynamicRecord>(
      items: records,
      padding: EdgeInsets.zero,
      onRefresh: () => ref
          .read(dynamicRecordsProvider(widget.entityCode).notifier)
          .load(search: _searchController.text),
      itemBuilder: (context, record, _) {
        final primaryKey = columnKeys.isNotEmpty ? columnKeys.first : 'id';
        final secondaryKey = columnKeys.length > 1 ? columnKeys[1] : null;
        final statusVal = record.data['status']?.toString();

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kRadius),
            side: BorderSide(color: border),
          ),
          child: ListTile(
            onTap: () => context.go(
              '/app/${widget.entityCode}/${record.id}',
              extra: {'record': record},
            ),
            title: Text(
              _formatCellValue(record.data[primaryKey], fieldMap[primaryKey]),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: secondaryKey != null
                ? Text(
                    _formatCellValue(
                      record.data[secondaryKey],
                      fieldMap[secondaryKey],
                    ),
                    style: TextStyle(color: textMuted, fontSize: 12.5),
                  )
                : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (statusVal != null)
                  AppBadge(
                    text: statusVal,
                    variant: _badgeVariantForValue(statusVal),
                  ),
                IconButton(
                  tooltip: 'Delete record',
                  icon: Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: () => _confirmDelete(record),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
