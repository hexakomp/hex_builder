import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_badge.dart';
import 'package:hex_erp/features/metadata/metadata.dart';

class _ModuleDefinition {
  final String code;
  final String title;
  final String description;
  final IconData icon;

  const _ModuleDefinition({
    required this.code,
    required this.title,
    required this.description,
    required this.icon,
  });
}

const List<_ModuleDefinition> _availableModules = [
  _ModuleDefinition(
    code: 'accounting',
    title: 'Accounting',
    description:
        'Manage customer invoices, GST percentages, payment statuses, and billing records.',
    icon: Icons.receipt_long_outlined,
  ),
  _ModuleDefinition(
    code: 'tickets',
    title: 'Tickets',
    description:
        'Track customer support tickets with priority levels and drag-and-drop Kanban boards.',
    icon: Icons.confirmation_number_outlined,
  ),
];

/// Read-only module status screen for company users.
/// Module enable/disable is managed exclusively in the Hexadmin Master Portal.
class ModulesScreen extends ConsumerWidget {
  const ModulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);
    final textMuted =
        semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    final bootstrapAsync = ref.watch(bootstrapProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(bootstrapProvider);
        await ref.read(bootstrapProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        children: [
          Text(
            'Modules',
            style: theme.textTheme.headlineSmall ??
                TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Contact Hexadmin to enable additional modules for your company.',
            style: theme.textTheme.bodyMedium?.copyWith(color: textMuted) ??
                TextStyle(fontFamily: kFontFamily, fontSize: 13, color: textMuted),
          ),
          const SizedBox(height: 20),
          bootstrapAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (err, _) => Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Failed to load module status: $err',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(bootstrapProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (bootstrap) => Column(
              children: _availableModules.map((mod) {
                final isActive = bootstrap.isModuleActive(mod.code);
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color ?? theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: border),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isActive
                              ? (semantic?.badgeBlueBg ?? kBadgeBlue)
                              : theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(kRadius),
                          border: Border.all(color: border),
                        ),
                        child: Icon(
                          mod.icon,
                          color: isActive
                              ? theme.colorScheme.primary
                              : textMuted,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  mod.title,
                                  style: TextStyle(
                                    fontFamily: kFontFamily,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                AppBadge(
                                  text: isActive ? 'Active' : 'Locked',
                                  variant: isActive
                                      ? AppBadgeVariant.success
                                      : AppBadgeVariant.warning,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mod.description,
                              style: TextStyle(
                                fontFamily: kFontFamily,
                                fontSize: 13,
                                color: textMuted,
                              ),
                            ),
                            if (!isActive) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Contact Hexadmin to enable additional modules.',
                                style: TextStyle(
                                  fontFamily: kFontFamily,
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
