import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../../dispatch_otp/screens/delivery_handshake_screen.dart';
import '../../ordering_vehicles/models/app_order.dart';
import '../../ordering_vehicles/screens/order_detail_screen.dart';
import '../../ordering_vehicles/services/order_service.dart';
import 'quote_detail_screen.dart';

class OrdersQuotesScreen extends StatelessWidget {
  final int initialTabIndex;

  const OrdersQuotesScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    final orderService = context.watch<OrderService>();
    final authService = context.watch<AuthService>();
    final profile = authService.currentProfile;
    final distributorId = profile?.id ?? '00000000-0000-0000-0000-000000000003';

    final liveOrders = orderService.activeOrdersForDistributor(distributorId);
    final historyOrders = orderService.historyOrdersForDistributor(distributorId);

    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex.clamp(0, 1),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (canPop) ...[
                        IconButton(
                          icon: const Icon(Icons.arrow_back, color: AppTheme.textMain),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                      ],
                      const Expanded(
                        child: Text(
                          'My Orders',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textMain,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh Orders',
                        icon: const Icon(Icons.refresh, color: Color(0xFF475569)),
                        onPressed: () {
                          orderService.loadOrders(
                            role: profile?.role ?? 'distributor',
                            userId: distributorId,
                          );
                        },
                      ),
                    ],
                  ),
                  TabBar(
                    labelColor: AppTheme.brandEmerald,
                    unselectedLabelColor: AppTheme.textMuted,
                    indicatorColor: AppTheme.brandEmerald,
                    indicatorWeight: 2.5,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: [
                      Tab(text: 'Live Orders (${liveOrders.length})'),
                      const Tab(text: 'Order History'),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppTheme.borderSubtle),
            Expanded(
              child: TabBarView(
                children: [
                  _OrderListTab(
                    orders: liveOrders,
                    isHistoryTab: false,
                    emptyIcon: Icons.local_shipping_outlined,
                    emptyTitle: 'No active orders right now',
                    emptySubtitle: 'Orders you confirm from the Cart will appear here with live factory updates.',
                  ),
                  _OrderListTab(
                    orders: historyOrders,
                    isHistoryTab: true,
                    emptyIcon: Icons.history_outlined,
                    emptyTitle: 'No completed orders yet',
                    emptySubtitle: 'Delivered orders verified via OTP handshake automatically move here.',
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

class _OrderListTab extends StatelessWidget {
  final List<AppOrder> orders;
  final bool isHistoryTab;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;

  const _OrderListTab({
    required this.orders,
    required this.isHistoryTab,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(emptyIcon, size: 54, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                emptyTitle,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textMain),
              ),
              const SizedBox(height: 6),
              Text(
                emptySubtitle,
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
              border: Border.all(
                color: order.isDispatchedOrOut
                    ? AppTheme.primaryBlue.withOpacity(0.45)
                    : AppTheme.borderSubtle,
                width: order.isDispatchedOrOut ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Order #${order.orderNumber}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(status: order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${order.totalPackages} pkg • ${order.totalUnits} units • ${order.vehicleTierName}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  isHistoryTab && order.deliveredAt != null
                      ? 'Delivered on ${DateFormatter.formatDateTime(order.deliveredAt)}'
                      : 'Placed ${DateFormatter.formatDateTime(order.createdAt)} • Est. Dispatch ${DateFormatter.formatDate(order.estimatedDispatchDate)}',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
                const Divider(height: 20, color: AppTheme.borderSubtle),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Approx.', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                        Text(
                          CurrencyFormatter.format(order.grandTotal),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                      label: const Text('Quotation', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => QuoteDetailScreen(
                              orderId: order.id,
                              orderNumber: order.orderNumber,
                              grandTotal: order.grandTotal,
                              vehicleTier: order.vehicleTierName,
                              subtotal: order.subtotal,
                              vehicleFare: order.vehicleFare,
                              taxAmount: order.taxAmount,
                              totalPackages: order.totalPackages,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    if (order.isDispatchedOrOut)
                      ElevatedButton.icon(
                        icon: const Icon(Icons.verified_user_outlined, size: 15),
                        label: const Text('OTP Handshake', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DeliveryHandshakeScreen(
                                orderId: order.id,
                                orderNumber: order.orderNumber,
                                initialOrder: order,
                              ),
                            ),
                          );
                        },
                      )
                    else
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          minimumSize: Size.zero,
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderDetailScreen(orderId: order.id, initialOrder: order),
                            ),
                          );
                        },
                        child: const Text('Details →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
