import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hex_erp/core/config/app_strings.dart';
import 'package:hex_erp/core/theme/app_theme.dart';
import 'package:hex_erp/core/widgets/app_metric_card.dart';
import 'package:hex_erp/features/auth/auth.dart';
import 'package:hex_erp/features/metadata/metadata.dart';
import 'dashboard_provider.dart';

/// Main landing dashboard screen. Metric labels are configurable via [AppStrings].
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(dashboardProvider.notifier).loadDashboardMetrics();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final authState = ref.watch(authProvider);
    final dashboardState = ref.watch(dashboardProvider);
    final user = authState.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 1100;

    final textMuted = semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);

    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboardMetrics(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Dashboard Overview Header
            Text(
              'Dashboard Overview',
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
              'Welcome back, ${user?.name ?? 'Admin User'}',
              style: theme.textTheme.bodyMedium?.copyWith(color: textMuted) ??
                  TextStyle(
                    fontFamily: kFontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: textMuted,
                  ),
            ),
            const SizedBox(height: 18),

            // Unlocked Modules Quick Access
            Builder(
              builder: (context) {
                final entities =
                    ref.watch(bootstrapProvider).valueOrNull?.entities ??
                        const [];
                if (entities.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final entity in entities)
                        ActionChip(
                          avatar: const Icon(Icons.bolt, size: 16),
                          label: Text(entity.label),
                          onPressed: () => context.go('/app/${entity.code}'),
                        ),
                      ActionChip(
                        avatar: const Icon(Icons.extension_outlined, size: 16),
                        label: const Text('Manage Modules'),
                        onPressed: () => context.go('/modules'),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Top Metric Cards Row / Grid
            if (isWide)
              Row(
                children: [
                  Expanded(
                    child: AppMetricCard(
                      title: AppStrings.dashMetric1Label,
                      value: '${dashboardState.totalEntities}',
                      subtitle: AppStrings.dashMetric1Subtitle,
                      valueColor: kPrimaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppMetricCard(
                      title: AppStrings.dashMetric2Label,
                      value: '${dashboardState.activeEntities}',
                      subtitle: AppStrings.dashMetric2Subtitle,
                      valueColor: kWarningColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppMetricCard(
                      title: AppStrings.dashMetric3Label,
                      value: '${dashboardState.archivedEntities}',
                      subtitle: AppStrings.dashMetric3Subtitle,
                      valueColor: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppMetricCard(
                      title: AppStrings.dashMetric4Label,
                      value: '${dashboardState.totalEntities}',
                      subtitle: AppStrings.dashMetric4Subtitle,
                      valueColor: kSuccessColor,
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
                          title: AppStrings.dashMetric1Label,
                          value: '${dashboardState.totalEntities}',
                          subtitle: AppStrings.dashMetric1Subtitle,
                          valueColor: kPrimaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppMetricCard(
                          title: AppStrings.dashMetric2Label,
                          value: '${dashboardState.activeEntities}',
                          subtitle: AppStrings.dashMetric2Subtitle,
                          valueColor: kWarningColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppMetricCard(
                          title: AppStrings.dashMetric3Label,
                          value: '${dashboardState.archivedEntities}',
                          subtitle: AppStrings.dashMetric3Subtitle,
                          valueColor: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppMetricCard(
                          title: AppStrings.dashMetric4Label,
                          value: '${dashboardState.totalEntities}',
                          subtitle: AppStrings.dashMetric4Subtitle,
                          valueColor: kSuccessColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // Lower Section: Quick Actions & System Status
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 7,
                    child: _buildQuickActionsCard(context),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 320,
                    child: _buildSystemStatusCard(context),
                  ),
                ],
              )
            else
              Column(
                children: [
                  _buildQuickActionsCard(context),
                  const SizedBox(height: 16),
                  _buildSystemStatusCard(context),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Builds the Quick Actions Card on the left
  Widget _buildQuickActionsCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final semantic = theme.extension<AppSemanticColors>();
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);

    return Container(
      constraints: const BoxConstraints(minHeight: 380),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: theme.textTheme.titleMedium ??
                TextStyle(
                  fontFamily: kFontFamily,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => context.push('/entities/create'),
                  borderRadius: BorderRadius.circular(kRadius),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(color: border, width: 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 18,
                          color: kPrimaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'NEW SALE',
                          style: TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: InkWell(
                  onTap: () => context.push('/entities/create'),
                  borderRadius: BorderRadius.circular(kRadius),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(color: border, width: 1.2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 18,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ADD PRODUCT',
                          style: TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds the System Status terminal card on the right
  Widget _buildSystemStatusCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: const BoxConstraints(minHeight: 380),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? kDarkSurface : kSidebarDark,
        borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: isDark ? kDarkBorder : kSidebarBorderDark, width: 1),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor,
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SYSTEM STATUS',
            style: TextStyle(
              fontFamily: kFontFamily,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFFCBD5E1),
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 20),
          _buildStatusRow(
            time: '[--:-- --]',
            tag: 'SYSTEM',
            tagColor: const Color(0xFF10B981),
            message: 'All services operational',
          ),
          const SizedBox(height: 14),
          _buildStatusRow(
            time: '[--:-- --]',
            tag: 'UPDATE',
            tagColor: const Color(0xFF60A5FA),
            message: 'Database synchronized',
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow({
    required String time,
    required String tag,
    required Color tagColor,
    required String message,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              time,
              style: TextStyle(
                fontFamily: kFontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tagColor,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              tag,
              style: TextStyle(
                fontFamily: kFontFamily,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: tagColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.only(left: 2),
          child: Text(
            message,
            style: const TextStyle(
              fontFamily: kFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Color(0xFF94A3B8),
            ),
          ),
        ),
      ],
    );
  }
}
