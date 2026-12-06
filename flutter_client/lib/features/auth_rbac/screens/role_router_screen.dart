import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import '../../distributor/screens/distributor_home_screen.dart';
import '../../notifications/services/notification_service.dart';
import '../../ordering_vehicles/services/order_service.dart';
import '../../staff/screens/staff_dashboard_screen.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class RoleRouterScreen extends StatefulWidget {
  const RoleRouterScreen({super.key});

  @override
  State<RoleRouterScreen> createState() => _RoleRouterScreenState();
}

class _RoleRouterScreenState extends State<RoleRouterScreen> {
  String? _lastSyncedSessionKey;

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    if (authService.isLoading) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryDark,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.accentAmber),
        ),
      );
    }

    if (!authService.isAuthenticated || authService.currentProfile == null) {
      return const LoginScreen();
    }

    final profile = authService.currentProfile!;
    final sessionKey = '${profile.id}:${profile.role}';
    if (_lastSyncedSessionKey != sessionKey) {
      _lastSyncedSessionKey = sessionKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<NotificationService>().setActiveUser(profile.id);
        context.read<OrderService>().loadOrders(role: profile.role, userId: profile.id);
      });
    }

    switch (profile.role) {
      case 'super_admin':
        return const AdminDashboardScreen();
      case 'staff':
        return const StaffDashboardScreen();
      case 'distributor':
      default:
        return const DistributorHomeScreen();
    }
  }
}
