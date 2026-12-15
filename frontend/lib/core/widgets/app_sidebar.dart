import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/app_strings.dart';
import 'custom_dialog.dart';
import '../../features/auth/auth.dart';
import '../../features/metadata/metadata.dart';

/// Navigation item model for sidebar menu items
class NavItem {
  final String label;
  final IconData icon;
  final String route;

  const NavItem({
    required this.label,
    required this.icon,
    required this.route,
  });
}

/// Enterprise navigation sidebar widget. Brand name and subtitle are
/// configurable via [AppStrings.sidebarBrandName] and [AppStrings.sidebarBrandSubtitle].
class AppSidebar extends ConsumerWidget {
  final String currentLocation;
  final bool isDrawer;

  const AppSidebar({
    super.key,
    required this.currentLocation,
    this.isDrawer = false,
  });

  static const List<NavItem> navItems = [
    NavItem(
      label: AppStrings.navHome,
      icon: Icons.home_outlined,
      route: '/dashboard',
    ),
    NavItem(
      label: AppStrings.navModules,
      icon: Icons.extension_outlined,
      route: '/modules',
    ),
  ];

  static IconData iconForCode(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'file-text':
        return Icons.description_outlined;
      case 'layers':
        return Icons.layers_outlined;
      case 'list':
        return Icons.list_alt_outlined;
      case 'kanban':
        return Icons.view_kanban_outlined;
      case 'users':
        return Icons.people_outline;
      case 'box':
        return Icons.inventory_2_outlined;
      case 'receipt':
        return Icons.receipt_long_outlined;
      case 'tag':
        return Icons.local_offer_outlined;
      case 'folder':
        return Icons.folder_outlined;
      case 'calendar':
        return Icons.calendar_today_outlined;
      default:
        return Icons.table_chart_outlined;
    }
  }

  void _handleLogout(BuildContext context, WidgetRef ref) {
    CustomDialog.showConfirmation(
      context: context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out of your account?',
      confirmLabel: 'Sign Out',
      onConfirm: () async {
        await ref.read(authProvider.notifier).logout();
        if (context.mounted) {
          context.go('/login');
        }
      },
    );
  }

  bool _isItemActive(NavItem item) {
    if (item.route == '/dashboard') {
      return currentLocation == '/dashboard' || currentLocation == '/';
    }
    return currentLocation.startsWith(item.route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final bootstrapAsync = ref.watch(bootstrapProvider);
    final user = authState.currentUser;
    final userName = user?.name;
    final displayName = (userName != null && userName.isNotEmpty) ? userName : 'Admin User';
    final userRole = (user?.role.isNotEmpty ?? false) ? user!.role : 'admin';
    final initialLetter = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A';

    final dynamicItems = <NavItem>[
      const NavItem(
        label: AppStrings.navHome,
        icon: Icons.home_outlined,
        route: '/dashboard',
      ),
      if (bootstrapAsync.valueOrNull != null)
        for (final entity in bootstrapAsync.valueOrNull!.entities)
          NavItem(
            label: entity.label,
            icon: iconForCode(entity.icon),
            route: '/app/${entity.code}',
          ),
      const NavItem(
        label: AppStrings.navModules,
        icon: Icons.extension_outlined,
        route: '/modules',
      ),
    ];

    return Container(
      width: double.infinity,
      color: const Color(0xFF0F172A),
      child: SafeArea(
        top: true,
        bottom: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ==========================================
            // 1. TOP LOGO & APP TITLE
            // ==========================================
            Padding(
              padding: const EdgeInsets.only(left: 18, right: 18, top: 20, bottom: 16),
              child: Row(
                children: [
                  // App Logo Box
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2563EB).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        'HB',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // App Title & Tagline
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.sidebarBrandName,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppStrings.sidebarBrandSubtitle,
                          style: GoogleFonts.inter(
                            color: const Color(0xFF94A3B8),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ==========================================
            // 2. MENU SECTION HEADER
            // ==========================================
            Padding(
              padding: const EdgeInsets.only(left: 18, right: 18, top: 12, bottom: 8),
              child: Text(
                'MENU',
                style: GoogleFonts.inter(
                  color: const Color(0xFF64748B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ),

            // ==========================================
            // 3. NAVIGATION ITEMS LIST (Dashboard, Unlocked Entities, Modules)
            // ==========================================
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 2),
                itemCount: dynamicItems.length,
                itemBuilder: (context, index) {
                  final item = dynamicItems[index];
                  final isSelected = _isItemActive(item);

                  return _SidebarItem(
                    item: item,
                    isSelected: isSelected,
                    onTap: () {
                      if (isDrawer) {
                        Navigator.of(context).pop();
                      }
                      context.go(item.route);
                    },
                  );
                },
              ),
            ),

            // ==========================================
            // 4. BOTTOM USER PROFILE & LOGOUT
            // ==========================================
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                border: Border(
                  top: BorderSide(color: Color(0xFF1E293B), width: 1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // User Avatar
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFFF97316),
                    child: Text(
                      initialLetter,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // User Name and Role
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          displayName,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          userRole,
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Logout Button
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    child: IconButton(
                      icon: const Icon(
                        Icons.logout_rounded,
                        size: 19,
                        color: Color(0xFF94A3B8),
                      ),
                      tooltip: AppStrings.navLogout,
                      splashRadius: 18,
                      hoverColor: const Color(0xFF1E293B),
                      onPressed: () => _handleLogout(context, ref),
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Single item in the left menu bar
class _SidebarItem extends StatefulWidget {
  final NavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;

    final Color bgColor;
    if (isSelected) {
      bgColor = const Color(0xFF132347); // Dark navy with blue tint matching active state
    } else if (_isHovered) {
      bgColor = const Color(0xFF1E293B);
    } else {
      bgColor = Colors.transparent;
    }

    final Color textColor = isSelected ? const Color(0xFF60A5FA) : const Color(0xFFCBD5E1);
    final Color iconColor = isSelected ? const Color(0xFF60A5FA) : const Color(0xFF94A3B8);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              right: isSelected
                  ? const BorderSide(color: Color(0xFF3B82F6), width: 3.5)
                  : BorderSide.none,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            children: [
              Icon(
                widget.item.icon,
                size: 18,
                color: iconColor,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  widget.item.label,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: textColor,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
