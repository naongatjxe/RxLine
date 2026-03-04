import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/license_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/app_theme.dart';
import '../utils/helpers.dart';
import 'pos/pos_screen.dart';
import 'inventory/product_list_screen.dart';
import 'inventory/category_list_screen.dart';
import 'transactions/transaction_list_screen.dart';
import 'users/user_list_screen.dart';
import 'settings/settings_screen.dart';
import 'restock/restock_screen.dart';
import 'returns/returns_screen.dart';
import 'backup/backup_restore_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<SettingsProvider>(context, listen: false).loadSettings();
      Provider.of<NotificationProvider>(context, listen: false)
          .startPeriodicCheck();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    if (user == null) return const SizedBox();

    // Build navigation items based on permissions
    final List<_NavItem> navItems = [];

    if (user.hasPermission('perm_pos')) {
      navItems.add(_NavItem(
        icon: Icons.point_of_sale,
        label: 'POS',
        screen: const PosScreen(),
      ));
    }
    if (user.hasPermission('perm_products')) {
      navItems.add(_NavItem(
        icon: Icons.inventory_2,
        label: 'Products',
        screen: const ProductListScreen(),
      ));
    }
    if (user.hasPermission('perm_categories')) {
      navItems.add(_NavItem(
        icon: Icons.category,
        label: 'Categories',
        screen: const CategoryListScreen(),
      ));
    }
    if (user.hasPermission('perm_transactions')) {
      navItems.add(_NavItem(
        icon: Icons.receipt_long,
        label: 'Transactions',
        screen: const TransactionListScreen(),
      ));
    }
    if (user.hasPermission('perm_restock')) {
      navItems.add(_NavItem(
        icon: Icons.move_to_inbox,
        label: 'Restock',
        screen: const RestockScreen(),
      ));
    }
    if (user.hasPermission('perm_returns')) {
      navItems.add(_NavItem(
        icon: Icons.assignment_return,
        label: 'Returns',
        screen: const ReturnsScreen(),
      ));
    }
    if (user.hasPermission('perm_users')) {
      navItems.add(_NavItem(
        icon: Icons.admin_panel_settings,
        label: 'Users',
        screen: const UserListScreen(),
      ));
    }
    if (user.hasPermission('perm_settings')) {
      navItems.add(_NavItem(
        icon: Icons.settings,
        label: 'Settings',
        screen: const SettingsScreen(),
      ));
      navItems.add(_NavItem(
        icon: Icons.backup,
        label: 'Backup',
        screen: const BackupRestoreScreen(),
      ));
    }

    if (_selectedIndex >= navItems.length) {
      _selectedIndex = 0;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 600;

    if (isWide) {
      // Tablet / landscape: NavigationRail
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: (index) {
                  setState(() => _selectedIndex = index);
                },
                extended: false,
                labelType: NavigationRailLabelType.selected,
                minWidth: 64,
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: IconButton(
                        onPressed: () => _confirmLogout(auth),
                        icon: const Icon(Icons.logout, color: AppTheme.dangerRed),
                        tooltip: 'Logout',
                      ),
                    ),
                  ),
                ),
                destinations: navItems
                    .map((item) => NavigationRailDestination(
                          icon: Icon(item.icon),
                          label: Text(item.label, style: const TextStyle(fontSize: 11)),
                        ))
                    .toList(),
              ),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(
                child: Column(
                  children: [
                    _buildLicenseWarningBanner(),
                    Expanded(
                      child: Stack(
                        children: [
                          navItems[_selectedIndex].screen,
                          Positioned(
                            top: 4,
                            right: 4,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildThemeToggle(),
                                _buildNotificationBell(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // Phone / narrow: BottomNavigationBar
      // Show max 5 items in bottom nav; overflow goes to "More" menu
      final bottomItems = navItems.length <= 5 ? navItems : navItems.sublist(0, 4);
      final overflowItems = navItems.length <= 5 ? <_NavItem>[] : navItems.sublist(4);
      final showMore = overflowItems.isNotEmpty;

      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _buildLicenseWarningBanner(),
              // Top bar with notification bell and logout
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    const Spacer(),
                    _buildThemeToggle(),
                    _buildNotificationBell(),
                    IconButton(
                      onPressed: () => _confirmLogout(auth),
                      icon: const Icon(Icons.logout, color: AppTheme.dangerRed),
                      tooltip: 'Logout',
                    ),
                  ],
                ),
              ),
              Expanded(child: navItems[_selectedIndex].screen),
            ],
          ),
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex < bottomItems.length + (showMore ? 1 : 0)
              ? _selectedIndex < bottomItems.length
                  ? _selectedIndex
                  : bottomItems.length
              : bottomItems.length,
          onTap: (index) {
            if (showMore && index == bottomItems.length) {
              _showMoreMenu(context, overflowItems, auth);
            } else {
              setState(() => _selectedIndex = index);
            }
          },
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 11,
          unselectedFontSize: 10,
          selectedItemColor: AppTheme.primaryGreen,
          unselectedItemColor: AppTheme.secondaryText(context),
          items: [
            ...bottomItems.map((item) => BottomNavigationBarItem(
                  icon: Icon(item.icon),
                  label: item.label,
                )),
            if (showMore)
              const BottomNavigationBarItem(
                icon: Icon(Icons.more_horiz),
                label: 'More',
              ),
          ],
        ),
      );
    }
  }

  Widget _buildLicenseWarningBanner() {
    return Consumer<LicenseProvider>(
      builder: (context, license, _) {
        if (!license.showWarning) return const SizedBox.shrink();

        final result = license.result!;
        Color bgColor;
        Color textColor;
        IconData icon;

        switch (result.status) {
          case 'critical':
            bgColor = AppTheme.dangerRed;
            textColor = Colors.white;
            icon = Icons.error;
            break;
          case 'warning':
            bgColor = AppTheme.warningAmber;
            textColor = Colors.black87;
            icon = Icons.warning_amber_rounded;
            break;
          default: // notice
            bgColor = Colors.blue.shade600;
            textColor = Colors.white;
            icon = Icons.info_outline;
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: bgColor,
          child: Row(
            children: [
              Icon(icon, color: textColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.message,
                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '${result.daysRemaining}d left',
                style: TextStyle(color: textColor.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeToggle() {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return IconButton(
          onPressed: () => themeProvider.toggle(),
          tooltip: themeProvider.isDark ? 'Light Mode' : 'Dark Mode',
          icon: Icon(
            themeProvider.isDark ? Icons.light_mode : Icons.dark_mode,
            color: themeProvider.isDark ? AppTheme.warningAmber : AppTheme.secondaryText(context),
          ),
        );
      },
    );
  }

  Widget _buildNotificationBell() {
    return Consumer<NotificationProvider>(
      builder: (context, notifProvider, _) {
        return IconButton(
          onPressed: () => _showNotificationPanel(context, notifProvider),
          tooltip: 'Notifications',
          icon: Badge(
            isLabelVisible: notifProvider.hasNotifications,
            label: Text(
              notifProvider.unreadCount > 99
                  ? '99+'
                  : '${notifProvider.unreadCount}',
              style: const TextStyle(fontSize: 9),
            ),
            child: Icon(
              notifProvider.hasNotifications
                  ? Icons.notifications_active
                  : Icons.notifications_none,
              color: notifProvider.hasNotifications
                  ? AppTheme.accentAmber
                  : AppTheme.secondaryText(context),
            ),
          ),
        );
      },
    );
  }

  void _showNotificationPanel(
      BuildContext context, NotificationProvider provider) {
    // Refresh before showing
    provider.checkNotifications();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          expand: false,
          builder: (ctx, scrollController) {
            return Consumer<NotificationProvider>(
              builder: (ctx, notif, _) {
                final expired = notif.notifications
                    .where((n) => n.type == NotificationType.expired)
                    .toList();
                final expiring = notif.notifications
                    .where((n) => n.type == NotificationType.expiringSoon)
                    .toList();

                return Column(
                  children: [
                    // Handle bar
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 4),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications,
                              color: AppTheme.primaryGreen),
                          const SizedBox(width: 8),
                          const Text('Notifications',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          const Spacer(),
                          Text(
                            '${notif.unreadCount} alert${notif.unreadCount == 1 ? '' : 's'}',
                            style: TextStyle(
                                color: AppTheme.secondaryText(context), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // Content
                    Expanded(
                      child: notif.notifications.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle_outline,
                                      size: 48,
                                      color: AppTheme.primaryGreen),
                                  const SizedBox(height: 8),
                                  Text('No alerts',
                                      style: TextStyle(
                                          color: AppTheme.secondaryText(context),
                                          fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Text('All products are in good standing',
                                      style: TextStyle(
                                          color: AppTheme.secondaryText(context),
                                          fontSize: 12)),
                                ],
                              ),
                            )
                          : ListView(
                              controller: scrollController,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              children: [
                                if (expired.isNotEmpty) ...[
                                  _sectionHeader(
                                    'Expired Products',
                                    '${expired.length}',
                                    AppTheme.dangerRed,
                                  ),
                                  ...expired.map((n) =>
                                      _notificationTile(n)),
                                ],
                                if (expiring.isNotEmpty) ...[
                                  _sectionHeader(
                                    'Expiring Soon (within 30 days)',
                                    '${expiring.length}',
                                    AppTheme.accentAmber,
                                  ),
                                  ...expiring.map((n) =>
                                      _notificationTile(n)),
                                ],
                              ],
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _sectionHeader(String title, String count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(count,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _notificationTile(AppNotification notification) {
    final isExpired = notification.type == NotificationType.expired;
    final color = isExpired ? AppTheme.dangerRed : AppTheme.accentAmber;
    final days = notification.product.daysToExpire;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      elevation: 0,
      color: color.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: color.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            isExpired ? Icons.warning_amber : Icons.schedule,
            color: color,
            size: 20,
          ),
        ),
        title: Text(
          notification.product.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          isExpired
              ? 'Expired on ${formatDate(notification.product.expirationDate)}'
              : days <= 0
                  ? 'Expires today'
                  : 'Expires in $days day${days == 1 ? '' : 's'}',
          style: TextStyle(color: color, fontSize: 11),
        ),
        trailing: Text(
          formatDate(notification.product.expirationDate),
          style: TextStyle(color: color, fontSize: 11),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(AuthProvider auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerRed,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await auth.logout();
  }

  void _showMoreMenu(BuildContext context, List<_NavItem> items, AuthProvider auth) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return ListTile(
                leading: Icon(item.icon, color: AppTheme.primaryGreen),
                title: Text(item.label),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _selectedIndex = 4 + index);
                },
              );
            }),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: AppTheme.dangerRed),
              title: const Text('Logout', style: TextStyle(color: AppTheme.dangerRed)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmLogout(auth);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final Widget screen;

  _NavItem({
    required this.icon,
    required this.label,
    required this.screen,
  });
}
