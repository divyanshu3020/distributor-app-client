import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/status_badge.dart';
import '../../dispatch_otp/screens/delivery_handshake_screen.dart';
import '../../quotes/screens/quote_detail_screen.dart';
import '../models/app_order.dart';
import '../services/order_service.dart';

class OrderDetailScreen extends StatelessWidget {
  final String orderId;
  final AppOrder? initialOrder;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  AppOrder? _findOrder(OrderService orderService) {
    for (final o in orderService.allOrders) {
      if (o.id == orderId) return o;
    }
    return initialOrder;
  }

  @override
  Widget build(BuildContext context) {
    final orderService = context.watch<OrderService>();
    final order = _findOrder(orderService);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(child: Text('Order could not be found.')),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Order #${order.orderNumber}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Summary Card
            Container(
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
                          '#${order.orderNumber}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryDark,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      StatusBadge(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildMetaRow(Icons.business_outlined, 'Distributor', order.distributorName),
                  const SizedBox(height: 6),
                  _buildMetaRow(
                    Icons.access_time,
                    'Ordered On',
                    DateFormatter.formatDateTime(order.createdAt),
                  ),
                  const SizedBox(height: 6),
                  _buildMetaRow(
                    Icons.event_available_outlined,
                    'Tentative Dispatch',
                    DateFormatter.formatDate(order.estimatedDispatchDate),
                  ),
                  if (order.deliveredAt != null) ...[
                    const SizedBox(height: 6),
                    _buildMetaRow(
                      Icons.verified_outlined,
                      'Delivered On',
                      DateFormatter.formatDateTime(order.deliveredAt),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Live Progress Stepper
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Factory & Dispatch Progress',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                  ),
                  const SizedBox(height: 12),
                  _OrderProgressTrack(currentStatus: order.status),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Products & Counts Card
            Container(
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
                      const Text(
                        'Products & Quantities',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${order.totalPackages} pkg • ${order.totalUnits} units',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (order.items.isEmpty)
                    Text(
                      'Order contains ${order.totalPackages} packages (${order.totalUnits} total units).',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    )
                  else
                    ...order.items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textMain,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.quantityPackages} pkg (${item.quantityUnits} units) @ ${CurrencyFormatter.format(item.unitPrice)}/unit',
                                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyFormatter.format(item.totalPrice),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Vehicle, Driver & Pricing Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Vehicle & Cost Breakdown',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                  ),
                  const SizedBox(height: 10),
                  _buildMetaRow(Icons.local_shipping_outlined, 'Vehicle Tier', order.vehicleTierName),
                  if (order.vehicleNumber != null && order.vehicleNumber!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildMetaRow(Icons.pin_outlined, 'Vehicle No.', order.vehicleNumber!),
                  ],
                  if (order.driverName != null && order.driverName!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildMetaRow(
                      Icons.person_outline,
                      'Driver',
                      '${order.driverName}${order.driverPhone != null ? ' (${order.driverPhone})' : ''}',
                    ),
                  ],
                  if (order.dispatchNotes != null && order.dispatchNotes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _buildMetaRow(Icons.notes_outlined, 'Dispatch Notes', order.dispatchNotes!),
                  ],
                  const Divider(height: 22, color: AppTheme.borderSubtle),
                  _buildAmountRow('Subtotal (Products)', CurrencyFormatter.format(order.subtotal)),
                  const SizedBox(height: 6),
                  _buildAmountRow('Assigned Freight', CurrencyFormatter.format(order.vehicleFare)),
                  const SizedBox(height: 6),
                  _buildAmountRow('Estimated GST (18%)', CurrencyFormatter.format(order.taxAmount)),
                  const Divider(height: 18, color: AppTheme.borderSubtle),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Grand Total',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                      ),
                      Text(
                        CurrencyFormatter.format(order.grandTotal),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.primaryBlue),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // View / Print Quotation Button
            CustomButton(
              text: 'View & Download Quotation (PDF)',
              icon: Icons.picture_as_pdf_outlined,
              variant: ButtonVariant.outline,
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
            const SizedBox(height: 12),

            // Delivery OTP Handshake CTA
            if (order.isDelivered)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBBF7D0)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified, color: Color(0xFF16A34A), size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Delivered & Verified via OTP Handshake',
                      style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF166534), fontSize: 13),
                    ),
                  ],
                ),
              )
            else if (order.isDispatchedOrOut)
              CustomButton(
                text: 'Driver Arrived — Start OTP Handshake',
                icon: Icons.verified_user_outlined,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.lock_clock_outlined, size: 18, color: AppTheme.textMuted),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Delivery OTP Handshake will unlock automatically once plant staff dispatches this order.',
                        style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMain),
          ),
        ),
      ],
    );
  }

  Widget _buildAmountRow(String label, String amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
        Text(amount, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textMain)),
      ],
    );
  }
}

class _OrderProgressTrack extends StatelessWidget {
  final String currentStatus;

  const _OrderProgressTrack({required this.currentStatus});

  static const _stages = [
    ('confirmed', 'Confirmed'),
    ('in_production', 'Production'),
    ('packing', 'Packing'),
    ('loading', 'Loading'),
    ('dispatched', 'Dispatched'),
    ('delivered', 'Delivered'),
  ];

  int _stageIndex(String status) {
    final s = status.toLowerCase();
    if (s == 'out_for_delivery') return 4;
    for (int i = 0; i < _stages.length; i++) {
      if (_stages[i].$1 == s) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIdx = _stageIndex(currentStatus);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_stages.length, (index) {
          final isDone = index <= currentIdx;
          final isCurrent = index == currentIdx;
          return Row(
            children: [
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isDone ? AppTheme.primaryBlue : const Color(0xFFE2E8F0),
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(color: AppTheme.accentAmber, width: 2.5)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isDone ? Icons.check : Icons.circle,
                      size: isDone ? 14 : 6,
                      color: isDone ? Colors.white : AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _stages[index].$2,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                      color: isDone ? AppTheme.primaryDark : AppTheme.textMuted,
                    ),
                  ),
                ],
              ),
              if (index < _stages.length - 1)
                Container(
                  width: 24,
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
                  color: index < currentIdx ? AppTheme.primaryBlue : const Color(0xFFE2E8F0),
                ),
            ],
          );
        }),
      ),
    );
  }
}
