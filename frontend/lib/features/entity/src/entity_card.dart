import 'package:flutter/material.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'models/entity_model.dart';

/// UI card displaying entity details, category chip, status badge, and action popup menu.
class EntityCard extends StatelessWidget {
  final EntityModel entity;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const EntityCard({
    super.key,
    required this.entity,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  AppBadgeVariant _getStatusVariant(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return AppBadgeVariant.success;
      case 'pending':
      case 'in-progress':
        return AppBadgeVariant.warning;
      case 'archived':
      case 'draft':
        return AppBadgeVariant.neutral;
      default:
        return AppBadgeVariant.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted = semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(kRadius),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Entity Leading Hex Icon
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: semantic?.badgeBlueBg ?? kBadgeBlue,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (semantic?.badgeBlueFg ?? kBadgeBlueFg).withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Entity Title & Description / Meta
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entity.title,
                        style: theme.textTheme.titleMedium ??
                            TextStyle(
                              fontFamily: kFontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (entity.description != null && entity.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          entity.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(color: textMuted) ??
                              TextStyle(
                                fontFamily: kFontFamily,
                                fontSize: 13,
                                color: textMuted,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8),
                      // Meta tags row: Category chip and Creation Date
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (entity.category != null && entity.category!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                entity.category!,
                                style: TextStyle(
                                  fontFamily: kFontFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          Text(
                            'Created ${_formatDate(entity.createdAt)}',
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontSize: 11,
                              color: textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Status Badge
                AppBadge(
                  text: entity.status,
                  variant: _getStatusVariant(entity.status),
                ),
                const SizedBox(width: 8),

                // Action Menu (Edit / Delete)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 20, color: textMuted),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(kRadiusSm),
                    side: BorderSide(color: border),
                  ),
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit?.call();
                    } else if (value == 'delete') {
                      onDelete?.call();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 16, color: theme.colorScheme.primary),
                          const SizedBox(width: 10),
                          const Text('Edit', style: TextStyle(fontFamily: kFontFamily, fontSize: 13)),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 16, color: kDangerColor),
                          SizedBox(width: 10),
                          Text('Delete', style: TextStyle(fontFamily: kFontFamily, fontSize: 13, color: kDangerColor)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
