import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/config/app_strings.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_button.dart';
import 'package:hex_erp/core/widgets/app_metric_card.dart';
import 'package:hex_erp/core/widgets/custom_dialog.dart';
import '../entity_card.dart';
import '../entity_provider.dart';
import '../models/entity_model.dart';

/// Screen listing all entities with search, category filtering, metrics, and CRUD shortcuts.
class EntityListScreen extends ConsumerStatefulWidget {
  const EntityListScreen({super.key});

  @override
  ConsumerState<EntityListScreen> createState() => _EntityListScreenState();
}

class _EntityListScreenState extends ConsumerState<EntityListScreen> {
  static const List<String> _categories = ['All', 'Architecture', 'Business', 'Design', 'Technology', 'Marketing'];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(entityProvider.notifier).fetchEntities();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleDelete(BuildContext context, EntityModel entity) {
    CustomDialog.showConfirmation(
      context: context,
      title: AppStrings.deleteEntity,
      message: AppStrings.deleteEntityConfirmation,
      confirmLabel: AppStrings.delete,
      onConfirm: () async {
        final success = await ref.read(entityProvider.notifier).deleteEntity(entity.id);
        if (context.mounted) {
          if (success) {
            CustomDialog.showSuccess(
              context: context,
              title: 'Deleted',
              message: 'Entity "${entity.title}" has been deleted.',
            );
          } else if (ref.read(entityProvider).errorMessage != null) {
            CustomDialog.showError(
              context: context,
              title: 'Error',
              message: ref.read(entityProvider).errorMessage!,
            );
          }
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final entityState = ref.watch(entityProvider);
    final entityNotifier = ref.read(entityProvider.notifier);
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 1100;

    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted = semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    final totalCount = entityState.entities.length;
    final activeCount = entityState.entities.where((e) => e.status == 'Active').length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => entityNotifier.fetchEntities(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header: Title + Create Button
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.entitiesTitle,
                            style: theme.textTheme.headlineSmall ??
                                TextStyle(
                                  fontFamily: kFontFamily,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                  letterSpacing: -0.4,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Manage and review domain entities in SQLite',
                            style: theme.textTheme.bodyMedium?.copyWith(color: textMuted) ??
                                TextStyle(
                                  fontFamily: kFontFamily,
                                  fontSize: 13,
                                  color: textMuted,
                                ),
                          ),
                        ],
                      ),
                    ),
                    AppButton(
                      label: AppStrings.createEntity,
                      icon: Icons.add,
                      onPressed: () => context.push('/entities/create'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Entity Metrics
                if (isWide)
                  Row(
                    children: [
                      Expanded(
                        child: AppMetricCard(
                          title: 'TOTAL ENTITIES',
                          value: '$totalCount',
                          subtitle: 'All tracked records',
                          valueColor: kPrimaryColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppMetricCard(
                          title: 'ACTIVE',
                          value: '$activeCount',
                          subtitle: 'Currently operational',
                          valueColor: kSuccessColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: AppMetricCard(
                          title: 'FILTERED RESULTS',
                          value: '${entityState.entities.length}',
                          subtitle: 'Matching active filters',
                          valueColor: kWarningColor,
                        ),
                      ),
                    ],
                  )
                else
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: AppMetricCard(
                              title: 'TOTAL',
                              value: '$totalCount',
                              subtitle: 'All records',
                              valueColor: kPrimaryColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppMetricCard(
                              title: 'ACTIVE',
                              value: '$activeCount',
                              subtitle: 'Operational',
                              valueColor: kSuccessColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                const SizedBox(height: 20),

                // Search & Filter Toolbar
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: border, width: 1),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          // Search Box
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              style: TextStyle(
                                fontFamily: kFontFamily,
                                fontSize: 13,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: AppStrings.searchHint,
                                prefixIcon: Icon(Icons.search, size: 18, color: textMuted),
                                suffixIcon: _searchController.text.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.clear, size: 16),
                                        onPressed: () {
                                          _searchController.clear();
                                          entityNotifier.setSearchQuery('');
                                        },
                                      )
                                    : null,
                                isDense: true,
                              ),
                              onChanged: (query) => entityNotifier.setSearchQuery(query),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Category Pills
                      SizedBox(
                        height: 32,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final cat = _categories[index];
                            final isSelected = (entityState.selectedCategory == null && cat == 'All') ||
                                (entityState.selectedCategory == cat);

                            return ChoiceChip(
                              label: Text(cat),
                              selected: isSelected,
                              onSelected: (_) {
                                entityNotifier.setCategoryFilter(cat == 'All' ? null : cat);
                              },
                              labelStyle: TextStyle(
                                fontFamily: kFontFamily,
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                              ),
                              selectedColor: theme.colorScheme.primary,
                              backgroundColor: theme.scaffoldBackgroundColor,
                              side: BorderSide(
                                color: isSelected ? theme.colorScheme.primary : border,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Entity List or States
                if (entityState.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (entityState.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(
                      child: Column(
                        children: [
                          const Icon(Icons.error_outline, size: 36, color: kDangerColor),
                          const SizedBox(height: 8),
                          Text(
                            entityState.errorMessage!,
                            style: const TextStyle(fontFamily: kFontFamily, color: kDangerColor, fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: AppStrings.retry,
                            variant: AppButtonVariant.outline,
                            onPressed: () => entityNotifier.fetchEntities(),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (entityState.entities.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 48, color: textMuted),
                          const SizedBox(height: 12),
                          Text(
                            AppStrings.noEntitiesFound,
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppButton(
                            label: AppStrings.createEntity,
                            icon: Icons.add,
                            variant: AppButtonVariant.outline,
                            onPressed: () => context.push('/entities/create'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: entityState.entities.length,
                    itemBuilder: (context, index) {
                      final item = entityState.entities[index];
                      return EntityCard(
                        entity: item,
                        onTap: () => context.push('/entities/edit/${item.id}'),
                        onEdit: () => context.push('/entities/edit/${item.id}'),
                        onDelete: () => _handleDelete(context, item),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
