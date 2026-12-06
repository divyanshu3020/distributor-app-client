import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../analytics/screens/admin_analytics_screen.dart';
import '../../analytics/services/analytics_service.dart';
import '../../announcements/screens/admin_announcements_screen.dart';
import '../../announcements/services/announcement_service.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../../dispatch_otp/screens/staff_dispatch_screen.dart';
import '../../inventory/screens/stock_management_screen.dart';
import '../../inventory/services/inventory_service.dart';
import '../../ordering_vehicles/screens/orders_pipeline_screen.dart';
import '../../ordering_vehicles/services/order_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    StockManagementScreen(),
    OrdersPipelineScreen(),
    StaffDispatchScreen(),
    AdminAnnouncementsScreen(),
    AdminAnalyticsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final orderService = context.watch<OrderService>();
    final inventoryService = context.watch<InventoryService>();
    final lowStockCount = inventoryService.products.where((p) => p.isBelowThreshold).length;
    final activeOrdersCount = orderService.pipelineOrders.length;
    final activeDispatchCount = orderService.activeDispatches.length;

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Super Admin Console',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${authService.currentProfile?.fullName ?? 'Owner'} • Full CRUD & Pricing',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<InventoryService>().loadProducts();
              context.read<AnnouncementService>().loadAnnouncements();
              context.read<AnalyticsService>().loadAnalytics();
              final profile = authService.currentProfile;
              if (profile != null) {
                context.read<OrderService>().loadOrders(role: profile.role, userId: profile.id);
              }
            },
          ),
          IconButton(
            tooltip: 'Switch User Role (Preview)',
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => _showRoleSwitchSheet(context),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => authService.signOut(),
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          selectedItemColor: const Color(0xFF0C831F),
          unselectedItemColor: const Color(0xFF64748B),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: [
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: lowStockCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$lowStockCount'),
                child: const Icon(Icons.inventory_2_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: lowStockCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$lowStockCount'),
                child: const Icon(Icons.inventory_2),
              ),
              label: 'Catalog',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: activeOrdersCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$activeOrdersCount'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: activeOrdersCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$activeOrdersCount'),
                child: const Icon(Icons.receipt_long),
              ),
              label: 'Orders',
            ),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: activeDispatchCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$activeDispatchCount'),
                child: const Icon(Icons.local_shipping_outlined),
              ),
              activeIcon: Badge(
                isLabelVisible: activeDispatchCount > 0,
                backgroundColor: AppTheme.badgeColor,
                label: Text('$activeDispatchCount'),
                child: const Icon(Icons.local_shipping),
              ),
              label: 'Dispatch',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.campaign_outlined),
              activeIcon: Icon(Icons.campaign),
              label: 'Updates',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart),
              label: 'Analytics',
            ),
          ],
        ),
      ),
    );
  }

  void _showRoleSwitchSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Switch Active Preview Role',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings, color: AppTheme.primaryDark),
              title: const Text('Super Admin (Owner)'),
              subtitle: const Text('Full catalog CRUD, R2 images, pricing, base fares & analytics'),
              onTap: () {
                context.read<AuthService>().switchDemoRole('super_admin');
                Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.badge_outlined, color: AppTheme.primaryBlue),
              title: const Text('Restricted Staff (Accountant/Marketing)'),
              subtitle: const Text('Create products, upload photos, stock & dispatch (No delete/price edits)'),
              onTap: () {
                context.read<AuthService>().switchDemoRole('staff');
                Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.storefront_outlined, color: Color(0xFF16A34A)),
              title: const Text('B2B Distributor'),
              subtitle: const Text('Catalog, cart, freight tiers, quotes & arrival OTP'),
              onTap: () {
                context.read<AuthService>().switchDemoRole('distributor');
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
