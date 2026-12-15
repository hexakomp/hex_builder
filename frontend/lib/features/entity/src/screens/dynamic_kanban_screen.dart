import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/network/api_exception.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/features/metadata/metadata.dart';
import '../dynamic_entity_provider.dart';
import '../models/dynamic_record.dart';

/// Metadata-driven Kanban board for /app/:entity/kanban with LongPressDraggable + DragTarget.
class DynamicKanbanScreen extends ConsumerWidget {
  final String entityCode;

  const DynamicKanbanScreen({
    super.key,
    required this.entityCode,
  });

  AppBadgeVariant _badgeVariant(String value) {
    switch (value.toLowerCase()) {
      case 'high':
      case 'overdue':
        return AppBadgeVariant.danger;
      case 'medium':
      case 'in progress':
        return AppBadgeVariant.warning;
      case 'resolved':
      case 'paid':
        return AppBadgeVariant.success;
      default:
        return AppBadgeVariant.info;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    final viewAsync = ref.watch(
      viewConfigProvider((entityCode: entityCode, viewType: 'kanban')),
    );
    final recordsAsync = ref.watch(dynamicRecordsProvider(entityCode));

    final entityLabel = ref
            .watch(bootstrapProvider)
            .valueOrNull
            ?.entities
            .where((e) => e.code == entityCode)
            .map((e) => e.label)
            .firstOrNull ??
        (entityCode[0].toUpperCase() + entityCode.substring(1));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
                    '$entityLabel Board',
                    style: theme.textTheme.headlineSmall ??
                        TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                  ),
                  Text(
                    'Long-press and drag cards between columns to update status',
                    style: theme.textTheme.bodySmall?.copyWith(color: textMuted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                    selected: const {'kanban'},
                    onSelectionChanged: (sel) {
                      if (sel.contains('list')) {
                        context.go('/app/$entityCode');
                      }
                    },
                  ),
                  const SizedBox(width: 12),
                  AppButton(
                    label: '+ New',
                    icon: Icons.add,
                    onPressed: () => context.go('/app/$entityCode/new'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: viewAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading board: $err')),
              data: (viewConfig) {
                final cfg = viewConfig.configJson;
                final groupByField = (cfg['group_by_field'] ??
                        cfg['group_by'] ??
                        'status')
                    .toString();
                final rawColumns = cfg['columns'] as List? ?? [];
                final columns = rawColumns.map((e) => e.toString()).toList();
                final titleField = (cfg['card_title'] ?? 'title').toString();
                final subtitleField =
                    (cfg['card_subtitle'] ?? 'customer_name').toString();
                final badgeField =
                    (cfg['badge_field'] ?? 'priority').toString();

                return recordsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (err, _) =>
                      Center(child: Text('Error loading records: $err')),
                  data: (records) {
                    return ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: columns.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (context, colIndex) {
                        final colName = columns[colIndex];
                        final colRecords = records
                            .where(
                              (r) =>
                                  r.data[groupByField]?.toString() == colName,
                            )
                            .toList();

                        return SizedBox(
                          width: 310,
                          child: DragTarget<DynamicRecord>(
                            onWillAcceptWithDetails: (details) =>
                                details.data.data[groupByField]?.toString() !=
                                colName,
                            onAcceptWithDetails: (details) async {
                              final record = details.data;
                              try {
                                await ref
                                    .read(dynamicRecordsProvider(entityCode)
                                        .notifier)
                                    .optimisticPatch(
                                  record.id,
                                  {groupByField: colName},
                                );
                              } on ApiException catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.message)),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to update: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                            builder: (context, candidateData, rejectedData) {
                              final isHighlighted = candidateData.isNotEmpty;
                              return Container(
                                decoration: BoxDecoration(
                                  color: isHighlighted
                                      ? theme.colorScheme.primary
                                          .withValues(alpha: 0.08)
                                      : (isDark
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFFF8FAFC)),
                                  borderRadius: BorderRadius.circular(kRadius),
                                  border: Border.all(
                                    color: isHighlighted
                                        ? theme.colorScheme.primary
                                        : border,
                                    width: isHighlighted ? 1.5 : 1,
                                  ),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          colName,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        AppBadge(
                                          text: '${colRecords.length}',
                                          variant: AppBadgeVariant.neutral,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Expanded(
                                      child: ListView.separated(
                                        itemCount: colRecords.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 10),
                                        itemBuilder: (context, idx) {
                                          final record = colRecords[idx];
                                          final card = _KanbanCard(
                                            record: record,
                                            title: record.data[titleField]
                                                    ?.toString() ??
                                                '#${record.id}',
                                            subtitle: record.data[subtitleField]
                                                    ?.toString() ??
                                                '',
                                            badgeText: record.data[badgeField]
                                                ?.toString(),
                                            badgeVariant: _badgeVariant(
                                              record.data[badgeField]
                                                      ?.toString() ??
                                                  '',
                                            ),
                                            border: border,
                                            textMuted: textMuted,
                                            onTap: () => context.go(
                                              '/app/$entityCode/${record.id}',
                                              extra: {'record': record},
                                            ),
                                          );

                                          return LongPressDraggable<
                                              DynamicRecord>(
                                            data: record,
                                            feedback: Material(
                                              elevation: 6,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      kRadius),
                                              child: SizedBox(
                                                width: 286,
                                                child: card,
                                              ),
                                            ),
                                            childWhenDragging: Opacity(
                                              opacity: 0.4,
                                              child: card,
                                            ),
                                            child: card,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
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
}

class _KanbanCard extends StatelessWidget {
  final DynamicRecord record;
  final String title;
  final String subtitle;
  final String? badgeText;
  final AppBadgeVariant badgeVariant;
  final Color border;
  final Color textMuted;
  final VoidCallback onTap;

  const _KanbanCard({
    required this.record,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.badgeVariant,
    required this.border,
    required this.textMuted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(kRadius),
      child: Container(
        decoration: BoxDecoration(
          color: theme.cardTheme.color ?? theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: border),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: textMuted),
              ),
            ],
            if (badgeText != null && badgeText!.isNotEmpty) ...[
              const SizedBox(height: 10),
              AppBadge(text: badgeText!, variant: badgeVariant),
            ],
          ],
        ),
      ),
    );
  }
}
