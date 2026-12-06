import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/product_image_box.dart';
import '../../../core/widgets/tag_factory.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../../notifications/services/notification_service.dart';
import '../../quotes/models/quotation.dart';
import '../../quotes/screens/quote_detail_screen.dart';
import '../../quotes/services/quote_service.dart';
import '../models/app_order.dart';
import '../models/cart_item.dart';
import '../services/cart_service.dart';
import '../services/order_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  String _vehicleAssetForTier(String tierId) {
    switch (tierId) {
      case 'auto':
        return 'assets/vehicles/auto.png';
      case 'tempo':
        return 'assets/vehicles/tempo.png';
      case 'mini_truck':
        return 'assets/vehicles/mini_truck.png';
      case 'heavy_truck':
      case 'truck':
      default:
        return 'assets/vehicles/truck.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartService = context.watch<CartService>();
    final authService = context.watch<AuthService>();
    final vehicle = cartService.predictedVehicle;
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Column(
        children: [
          // Clean Header Matching Catalog Screen (Just "Cart")
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cart',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textMain,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (!cartService.isEmpty)
                        Text(
                          '${cartService.itemCount} ${cartService.itemCount == 1 ? 'item' : 'items'} • ${cartService.totalPackages} pkgs (${cartService.totalUnits} pcs)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                if (!cartService.isEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.delete_sweep_outlined, size: 17, color: AppTheme.alertRed),
                    label: const Text(
                      'Clear',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.alertRed,
                      ),
                    ),
                    onPressed: () => cartService.clearCart(),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.borderSubtle),

          Expanded(
            child: cartService.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              size: 56,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Your cart is empty',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Add product packages from Catalog to build your quotation receipt.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // RECEIPT SHEET CARD
                        Container(
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.borderSubtle),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primaryDark.withOpacity(0.05),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Receipt Header + Single Canonical Tag Slot
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'ESTIMATE RECEIPT',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.textMuted,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          DateFormatter.formatDate(DateTime.now()),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ),
                                    TagFactory.build(AppTagType.approx, compact: true),
                                  ],
                                ),
                              ),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),

                              // 2. Line Items inside Receipt
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: cartService.itemList.length,
                                  separatorBuilder: (_, __) =>
                                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                  itemBuilder: (context, idx) =>
                                      _buildReceiptLineItem(cartService, cartService.itemList[idx]),
                                ),
                              ),

                              const _PerforatedReceiptDivider(),

                              // 3. Logistics & Dispatch Sub-Details (Secondary Visual Weight)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            width: 34,
                                            height: 34,
                                            color: const Color(0xFFF8FAFC),
                                            padding: const EdgeInsets.all(3),
                                            child: Image.asset(
                                              _vehicleAssetForTier(vehicle.tierId),
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, __, ___) => const Icon(
                                                Icons.local_shipping_outlined,
                                                size: 18,
                                                color: AppTheme.textMuted,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                vehicle.tierName,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.textMain,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                'Auto-assigned for ${cartService.totalPackages} total pkgs',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  color: AppTheme.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          CurrencyFormatter.format(cartService.pricing.vehicleFare),
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMain,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.event_available_outlined,
                                          size: 15,
                                          color: AppTheme.textMuted,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            cartService.hasMadeToOrder
                                                ? 'Est. Dispatch (includes Made-to-Order queue)'
                                                : 'Est. Dispatch (ready stock batch)',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppTheme.textMuted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          DateFormatter.formatDate(cartService.estimatedDispatchDate),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMain,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              const _PerforatedReceiptDivider(),

                              // 4. Financial Totals Breakdown (Small Secondary Lines)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                                child: Column(
                                  children: [
                                    _buildSummaryLine(
                                      'Items Subtotal',
                                      CurrencyFormatter.format(cartService.pricing.subtotal),
                                    ),
                                    const SizedBox(height: 6),
                                    _buildSummaryLine(
                                      'Est. Freight Allocation',
                                      CurrencyFormatter.format(cartService.pricing.vehicleFare),
                                    ),
                                    const SizedBox(height: 6),
                                    _buildSummaryLine(
                                      'Est. GST (18%)',
                                      CurrencyFormatter.format(cartService.pricing.taxAmount),
                                    ),
                                  ],
                                ),
                              ),

                              // 5. Gradient Total Highlight Strip (Highest Visual Hierarchy)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                                decoration: const BoxDecoration(
                                  gradient: AppTheme.heroGradient,
                                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(15)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Estimated Total',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Locked quotation PDF issued on confirm',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      CurrencyFormatter.formatApprox(cartService.pricing.grandTotal),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Compact Delivery Instructions Field
                        TextField(
                          controller: _notesController,
                          style: const TextStyle(fontSize: 13, color: AppTheme.textMain),
                          decoration: InputDecoration(
                            hintText: 'Add optional delivery gate / bay note...',
                            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            prefixIcon: const Icon(Icons.notes_outlined, size: 18, color: AppTheme.textMuted),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppTheme.borderSubtle),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Gradient Primary Checkout Button
                        CustomButton(
                          text: 'Confirm Order & Lock Quotation',
                          icon: Icons.check_circle_outline,
                          isLoading: cartService.isPlacingOrder,
                          onPressed: () async {
                            final profile = authService.currentProfile;
                            final distributorId =
                                profile?.id ?? '00000000-0000-0000-0000-000000000003';
                            final distributorName =
                                profile?.businessName ?? profile?.fullName ?? 'Distributor Partner';
                            final notifService = context.read<NotificationService>();

                            final result = await cartService.placeOrder(
                              distributorId: distributorId,
                              distributorName: distributorName,
                              notificationService: notifService,
                              deliveryNotes: _notesController.text.trim().isEmpty
                                  ? null
                                  : _notesController.text.trim(),
                            );

                            if (result != null && context.mounted) {
                              final quoteService = context.read<QuoteService>();
                              final orderService = context.read<OrderService>();
                              final newOrder = AppOrder(
                                id: result['orderId'],
                                orderNumber: result['orderNumber'],
                                distributorId: distributorId,
                                distributorName:
                                    result['distributorName'] as String? ?? distributorName,
                                status: 'confirmed',
                                subtotal: (result['subtotal'] as num).toDouble(),
                                vehicleTierId: cartService.predictedVehicle.tierId,
                                vehicleTierName: result['vehicleTier'] as String,
                                vehicleFare: (result['vehicleFare'] as num).toDouble(),
                                taxAmount: (result['taxAmount'] as num).toDouble(),
                                grandTotal: (result['grandTotal'] as num).toDouble(),
                                totalPackages: result['totalPackages'] as int,
                                totalUnits: result['totalUnits'] as int,
                                hasMadeToOrder: result['hasMadeToOrder'] as bool? ?? false,
                                estimatedDispatchDate:
                                    result['estimatedDispatch'] as DateTime,
                                items:
                                    (result['items'] as List<OrderItemSummary>?) ?? const [],
                                dispatchNotes: _notesController.text.trim().isEmpty
                                    ? null
                                    : _notesController.text.trim(),
                                createdAt: DateTime.now(),
                              );
                              final newQuote = Quotation(
                                id: 'q-${result['orderId']}',
                                quoteNumber: result['quoteNumber'] as String,
                                orderId: result['orderNumber'] as String,
                                distributorId: distributorId,
                                finalSubtotal: (result['subtotal'] as num).toDouble(),
                                vehicleFare: (result['vehicleFare'] as num).toDouble(),
                                taxAmount: (result['taxAmount'] as num).toDouble(),
                                grandTotal: (result['grandTotal'] as num).toDouble(),
                                status: 'locked',
                                createdAt: DateTime.now(),
                              );
                              orderService.registerNewOrder(newOrder);
                              quoteService.addLocalOrder(newOrder);
                              quoteService.addLocalQuote(newQuote);

                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => QuoteDetailScreen(
                                    orderId: result['orderId'],
                                    orderNumber: result['orderNumber'],
                                    quoteNumber: result['quoteNumber'],
                                    grandTotal: (result['grandTotal'] as num).toDouble(),
                                    subtotal: (result['subtotal'] as num).toDouble(),
                                    vehicleFare: (result['vehicleFare'] as num).toDouble(),
                                    taxAmount: (result['taxAmount'] as num).toDouble(),
                                    vehicleTier: result['vehicleTier'] as String,
                                    totalPackages: result['totalPackages'] as int,
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptLineItem(CartService cartService, CartItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: ProductImageBox(
                  imageUrl: item.product.imageUrl,
                  category: item.product.category,
                  iconSize: 18,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.totalUnits} pcs (${item.product.unitsPerPackage}/pkg)${item.isMadeToOrder ? ' • Backorder' : ''}',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: item.isMadeToOrder ? AppTheme.backorderOrange : AppTheme.textMuted,
                        fontWeight: item.isMadeToOrder ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 16, color: AppTheme.textMuted),
                onPressed: () => cartService.removeItem(item.product.id),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.only(left: 6),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildMiniStepperBtn(
                      icon: Icons.remove,
                      onTap: () => cartService.updatePackages(item.product.id, item.packages - 1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '${item.packages} pkg${item.packages == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: AppTheme.textMain,
                        ),
                      ),
                    ),
                    _buildMiniStepperBtn(
                      icon: Icons.add,
                      onTap: () => cartService.updatePackages(item.product.id, item.packages + 1),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(item.subtotalApprox),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMain,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryLine(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStepperBtn({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Icon(icon, size: 15, color: AppTheme.brandEmerald),
      ),
    );
  }
}

class _PerforatedReceiptDivider extends StatelessWidget {
  const _PerforatedReceiptDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dashCount = (constraints.maxWidth / 9).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(dashCount, (_) {
              return Container(
                width: 5,
                height: 1,
                color: const Color(0xFFCBD5E1),
              );
            }),
          );
        },
      ),
    );
  }
}
