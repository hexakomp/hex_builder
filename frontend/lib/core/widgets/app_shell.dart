import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../features/ai_chat/ai_chat.dart';
import '../../features/metadata/metadata.dart';
import '../theme/app_theme.dart';
import 'app_sidebar.dart';
import 'theme_toggle_button.dart';

/// Global responsive Enterprise AppShell providing persistent sidebar, top navigation bar,
/// AI Agent Right Sidebar, and responsive content canvas matching the Hexbase design system.
class AppShell extends ConsumerStatefulWidget {
  final Widget child;
  final String currentLocation;

  const AppShell({
    super.key,
    required this.child,
    required this.currentLocation,
  });

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _getPageTitle() {
    if (widget.currentLocation.startsWith('/modules')) {
      return 'Modules';
    }
    if (widget.currentLocation.startsWith('/app/')) {
      final segments = Uri.parse(widget.currentLocation).pathSegments;
      if (segments.length >= 2) {
        final code = segments[1];
        final entities =
            ref.read(bootstrapProvider).valueOrNull?.entities ?? const [];
        for (final e in entities) {
          if (e.code == code) return e.label;
        }
        return code[0].toUpperCase() + code.substring(1);
      }
    }
    for (final item in AppSidebar.navItems) {
      if (widget.currentLocation.startsWith(item.route)) {
        return item.label;
      }
    }
    if (widget.currentLocation.startsWith('/entities')) {
      return 'Entities';
    }
    return 'Dashboard';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;
    final isChatOpen = ref.watch(chatSidebarOpenProvider);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: theme.scaffoldBackgroundColor,
      // Mobile / Tablet Left Navigation Drawer
      drawer: isDesktop
          ? null
          : Drawer(
              backgroundColor: kSidebarDark,
              child: AppSidebar(
                currentLocation: widget.currentLocation,
                isDrawer: true,
              ),
            ),
      // Mobile / Tablet Right AI Assistant Overlay Drawer
      endDrawer: isDesktop
          ? null
          : Drawer(
              width: screenWidth > 420 ? 380 : screenWidth * 0.88,
              backgroundColor: kSidebarDark,
              child: const AiChatSidebar(
                isDrawer: true,
              ),
            ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Guard against transient degenerate constraints (e.g., 1x1 during browser/DevTools resize)
          if (constraints.maxWidth < 56 || constraints.maxHeight < 56) {
            return const SizedBox.shrink();
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Main Sidebar (Desktop)
              if (isDesktop)
                SizedBox(
                  width: 250,
                  child: AppSidebar(
                    currentLocation: widget.currentLocation,
                    isDrawer: false,
                  ),
                ),

              // Main Canvas Content Area
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTopHeader(context, isDesktop, isChatOpen),
                    Expanded(
                      child: widget.child,
                    ),
                  ],
                ),
              ),

              // Right AI Chat Sidebar Panel (Desktop)
              if (isDesktop && isChatOpen)
                const SizedBox(
                  width: 360,
                  child: AiChatSidebar(
                    isDrawer: false,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Builds the top navigation header bar
  Widget _buildTopHeader(BuildContext context, bool isDesktop, bool isChatOpen) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = theme.extension<AppSemanticColors>();
    final isDark = theme.brightness == Brightness.dark;
    final textMuted = semantic?.textMuted ?? (isDark ? kDarkTextMuted : kLightTextMuted);
    final border = semantic?.border ?? (isDark ? kDarkBorder : kLightBorder);

    final now = DateTime.now();
    final formattedDate = DateFormat('EEE, d MMM, yyyy').format(now);

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final isCompact = availableWidth < 600;
        final showDate = availableWidth >= 640;
        final showOnlineText = availableWidth >= 480;
        final showChatText = availableWidth >= 380;
        final itemGap = isCompact ? 6.0 : 10.0;

        return Container(
          height: 56,
          decoration: BoxDecoration(
            color: theme.appBarTheme.backgroundColor ?? colorScheme.surface,
            border: Border(
              bottom: BorderSide(color: border, width: 1),
            ),
          ),
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20),
          child: Row(
            children: [
              if (!isDesktop) ...[
                IconButton(
                  icon: Icon(Icons.menu, color: colorScheme.onSurface),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
                SizedBox(width: isCompact ? 4 : 8),
              ],
              Expanded(
                child: Text(
                  _getPageTitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium ??
                      TextStyle(
                        fontFamily: kFontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                ),
              ),
              SizedBox(width: itemGap),

              // Date badge (hidden on narrow mobile viewports)
              if (showDate) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color ?? colorScheme.surface,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    formattedDate,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12, color: textMuted) ??
                        TextStyle(
                          fontFamily: kFontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textMuted,
                        ),
                  ),
                ),
                SizedBox(width: itemGap),
              ],

              // Online Status badge
              Tooltip(
                message: 'Online',
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: showOnlineText ? 10 : 8,
                    vertical: showOnlineText ? 5 : 8,
                  ),
                  decoration: BoxDecoration(
                    color: semantic?.badgeGreenBg ?? kBadgeGreen,
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(color: (semantic?.badgeGreenFg ?? kBadgeGreenFg).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: semantic?.badgeGreenFg ?? kBadgeGreenFg,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (showOnlineText) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Online',
                          style: TextStyle(
                            fontFamily: kFontFamily,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: semantic?.badgeGreenFg ?? kBadgeGreenFg,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(width: itemGap),

              // Theme Toggle Button
              ThemeToggleButton(compact: isCompact),
              SizedBox(width: itemGap),

              // AI Chat Header Toggle Button
              Tooltip(
                message: 'AI Chat',
                child: InkWell(
                  onTap: () {
                    if (isDesktop) {
                      ref.read(chatSidebarOpenProvider.notifier).state = !isChatOpen;
                    } else {
                      _scaffoldKey.currentState?.openEndDrawer();
                    }
                  },
                  borderRadius: BorderRadius.circular(kRadius),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: showChatText ? 10 : 8,
                      vertical: showChatText ? 5 : 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: isChatOpen
                          ? LinearGradient(
                              colors: [colorScheme.primary, colorScheme.primary.withValues(alpha: 0.8)],
                            )
                          : null,
                      color: isChatOpen ? null : (theme.cardTheme.color ?? colorScheme.surface),
                      borderRadius: BorderRadius.circular(kRadius),
                      border: Border.all(
                        color: isChatOpen
                            ? colorScheme.primary
                            : border,
                      ),
                      boxShadow: isChatOpen
                          ? [
                              BoxShadow(
                                color: colorScheme.primary.withValues(alpha: 0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 14,
                          color: isChatOpen ? Colors.white : colorScheme.primary,
                        ),
                        if (showChatText) ...[
                          const SizedBox(width: 6),
                          Text(
                            'AI Chat',
                            style: TextStyle(
                              fontFamily: kFontFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isChatOpen ? Colors.white : colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

