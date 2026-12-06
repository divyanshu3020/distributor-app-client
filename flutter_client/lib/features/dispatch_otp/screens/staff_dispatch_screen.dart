import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/status_badge.dart';
import '../../ordering_vehicles/models/app_order.dart';
import '../../ordering_vehicles/screens/order_detail_screen.dart';
import '../../ordering_vehicles/services/order_service.dart';

class StaffDispatchScreen extends StatelessWidget {
  const StaffDispatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orderService = context.watch<OrderService>();
    final activeDispatches = orderService.activeDispatches;
    final deliveredDispatches = orderService.deliveredDispatches;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dispatch Line-Up & History',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Track trucks currently in transit and deliveries verified via OTP.',
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 10),
                  TabBar(
                    labelColor: AppTheme.primaryBlue,
                    unselectedLabelColor: AppTheme.textMuted,
                    indicatorColor: AppTheme.primaryBlue,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: [
                      Tab(text: 'Dispatched (${activeDispatches.length})'),
                      Tab(text: 'Delivered (${deliveredDispatches.length})'),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.borderSubtle),
            Expanded(
              child: TabBarView(
                children: [
                  _DispatchListTab(
                    orders: activeDispatches,
                    isDeliveredTab: false,
                    emptyIcon: Icons.local_shipping_outlined,
                    emptyText: 'No trucks currently out in Dispatched status.',
                  ),
                  _DispatchListTab(
                    orders: deliveredDispatches,
                    isDeliveredTab: true,
                    emptyIcon: Icons.verified_outlined,
                    emptyText: 'Completed OTP deliveries will appear here.',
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

class _DispatchListTab extends StatelessWidget {
  final List<AppOrder> orders;
  final bool isDeliveredTab;
  final IconData emptyIcon;
  final String emptyText;

  const _DispatchListTab({
    required this.orders,
    required this.isDeliveredTab,
    required this.emptyIcon,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(emptyIcon, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 10),
              Text(
                emptyText,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => OrderDetailScreen(orderId: order.id, initialOrder: order),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceWhite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        order.distributorName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: order.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '#${order.orderNumber} • ${order.totalPackages} pkg • ${CurrencyFormatter.format(order.grandTotal)}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted),
                ),
                const Divider(height: 18, color: AppTheme.borderSubtle),
                Row(
                  children: [
                    const Icon(Icons.local_shipping, size: 15, color: AppTheme.primaryBlue),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${order.vehicleNumber ?? 'Vehicle N/A'} • ${order.driverName ?? 'Driver N/A'}${order.driverPhone != null ? ' (${order.driverPhone})' : ''}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMain),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  isDeliveredTab && order.deliveredAt != null
                      ? 'Delivered via OTP on ${DateFormatter.formatDateTime(order.deliveredAt)}'
                      : 'Awaiting Distributor Arrival OTP Handshake',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDeliveredTab ? const Color(0xFF15803D) : const Color(0xFF0369A1),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
