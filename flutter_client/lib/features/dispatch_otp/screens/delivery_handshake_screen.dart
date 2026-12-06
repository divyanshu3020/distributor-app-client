import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/status_badge.dart';
import '../../notifications/services/notification_service.dart';
import '../../ordering_vehicles/models/app_order.dart';
import '../../ordering_vehicles/services/order_service.dart';
import '../services/dispatch_service.dart';

class DeliveryHandshakeScreen extends StatefulWidget {
  final String orderId;
  final String orderNumber;
  final AppOrder? initialOrder;

  const DeliveryHandshakeScreen({
    super.key,
    required this.orderId,
    required this.orderNumber,
    this.initialOrder,
  });

  @override
  State<DeliveryHandshakeScreen> createState() => _DeliveryHandshakeScreenState();
}

class _DeliveryHandshakeScreenState extends State<DeliveryHandshakeScreen> {
  bool _otpDispatched = false;
  String? _maskedPhone;
  String? _demoOtp;
  final TextEditingController _otpController = TextEditingController();
  bool _deliveryCompleted = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  AppOrder? _resolveLiveOrder(OrderService orderService) {
    for (final o in orderService.allOrders) {
      if (o.id == widget.orderId || o.orderNumber == widget.orderNumber) {
        return o;
      }
    }
    return widget.initialOrder;
  }

  String _maskPhone(String? phone) {
    if (phone == null || phone.trim().length < 6) return 'Assigned Driver Phone';
    final trimmed = phone.trim();
    return '${trimmed.substring(0, 6)}***${trimmed.substring(trimmed.length - 3)}';
  }

  void _acknowledgeArrival(AppOrder? liveOrder) async {
    final dispatchService = context.read<DispatchService>();
    final orderService = context.read<OrderService>();

    final result = await dispatchService.acknowledgeArrivalAndSendOtp(
      widget.orderId,
      driverPhone: liveOrder?.driverPhone,
    );

    if (!mounted) return;

    if (result != null) {
      orderService.markOtpSent(widget.orderId);
      setState(() {
        _otpDispatched = true;
        _maskedPhone = result['driverPhoneMasked']?.toString() ?? _maskPhone(liveOrder?.driverPhone);
        _demoOtp = result['demoOtp']?.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('OTP sent to driver\'s phone (${_maskedPhone ?? 'Registered Phone'})!'),
          backgroundColor: AppTheme.successGreen,
        ),
      );
    } else if (dispatchService.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dispatchService.errorMessage!),
          backgroundColor: AppTheme.alertRed,
        ),
      );
    }
  }

  void _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit code provided by the driver.'),
          backgroundColor: AppTheme.alertRed,
        ),
      );
      return;
    }

    final dispatchService = context.read<DispatchService>();
    final orderService = context.read<OrderService>();
    final notifService = context.read<NotificationService>();

    final success = await dispatchService.verifyOtpAndCompleteDelivery(
      orderId: widget.orderId,
      otp: otp,
    );

    if (!mounted) return;

    if (success) {
      orderService.markDelivered(widget.orderId, notificationService: notifService);
      setState(() {
        _deliveryCompleted = true;
      });
    } else if (dispatchService.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(dispatchService.errorMessage!),
          backgroundColor: AppTheme.alertRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dispatchService = context.watch<DispatchService>();
    final orderService = context.watch<OrderService>();
    final liveOrder = _resolveLiveOrder(orderService);

    final effectiveStatus = _deliveryCompleted
        ? 'delivered'
        : (_otpDispatched ? 'out_for_delivery' : (liveOrder?.status ?? 'confirmed'));

    final isDelivered = effectiveStatus.toLowerCase() == 'delivered';
    final isDispatchedReady =
        effectiveStatus.toLowerCase() == 'dispatched' || effectiveStatus.toLowerCase() == 'out_for_delivery';
    final isStep1Done = _otpDispatched || effectiveStatus.toLowerCase() == 'out_for_delivery';

    final vehicleDisplay = (liveOrder?.vehicleNumber != null && liveOrder!.vehicleNumber!.trim().isNotEmpty)
        ? '${liveOrder.vehicleNumber} (${liveOrder.vehicleTierName})'
        : (liveOrder?.vehicleTierName ?? 'Pending Vehicle Assignment');

    final driverDisplay = (liveOrder?.driverName != null && liveOrder!.driverName!.trim().isNotEmpty)
        ? '${liveOrder.driverName}${liveOrder.driverPhone != null ? ' (${liveOrder.driverPhone})' : ''}'
        : 'Driver details will appear once dispatched by plant staff';

    final maskedPhoneDisplay = _maskedPhone ?? _maskPhone(liveOrder?.driverPhone);

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text('Delivery Handshake #${widget.orderNumber}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Order Meta
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite,
                borderRadius: BorderRadius.circular(12),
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
                          'Order #${widget.orderNumber}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.primaryDark),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: effectiveStatus),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: AppTheme.borderSubtle),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.local_shipping, size: 18, color: AppTheme.primaryBlue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Vehicle: $vehicleDisplay',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textMain),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.person_pin, size: 18, color: AppTheme.textMuted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Driver: $driverDisplay',
                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (isDelivered) ...[
              // Delivery Completed Certificate
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFBBF7D0), width: 2),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.check_circle, size: 64, color: Color(0xFF16A34A)),
                    const SizedBox(height: 12),
                    const Text(
                      'Delivery Verified & Complete!',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF166534)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'This order has been moved to your Order History and marked Delivered on factory dashboards.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF15803D)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Text(
                        '"Bhagwati Plastics CLEARANCE: OTP verified successfully. Hand over goods to the distributor. Delivery complete."',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Color(0xFF166534)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 20),
                    CustomButton(
                      text: 'Done & Back to Orders',
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                    ),
                  ],
                ),
              ),
            ] else if (!isDispatchedReady) ...[
              // Locked Gate until order reaches Dispatched status
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.lock_clock_outlined, size: 32, color: Color(0xFFD97706)),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'OTP Handshake Unlocks After Dispatch',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your order #${widget.orderNumber} is currently in "$effectiveStatus" stage. Once plant staff assigns the driver and marks it Dispatched, you can trigger the driver arrival OTP here.',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ] else ...[
              // Handshake Steps (Strictly 2 Steps)
              const Text(
                '2-Step Delivery OTP Handshake',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textMain),
              ),
              const SizedBox(height: 6),
              const Text(
                'Step 1 triggers the OTP to your assigned driver. Step 2 verifies the code with the driver to complete delivery.',
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 16),

              // Step 1: Trigger OTP on Driver Arrival
              _buildStepCard(
                stepNumber: '1',
                title: 'Trigger OTP on Driver Arrival',
                description:
                    'When the delivery vehicle pulls in, tap below to send a 6-digit OTP to ${liveOrder?.driverName ?? 'the driver'} ($maskedPhoneDisplay).',
                isDone: isStep1Done,
                isActive: !isStep1Done,
                child: !isStep1Done
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: CustomButton(
                          text: 'Send OTP to Driver',
                          icon: Icons.notifications_active_outlined,
                          isLoading: dispatchService.isLoading,
                          onPressed: () => _acknowledgeArrival(liveOrder),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 14),

              // Step 2: Enter Verbal OTP from Driver
              _buildStepCard(
                stepNumber: '2',
                title: 'Enter Verbal Driver OTP',
                description:
                    'Ask the driver for the 6-digit OTP sent to $maskedPhoneDisplay and submit below to mark this order delivered.',
                isDone: _deliveryCompleted,
                isActive: isStep1Done,
                child: isStep1Done
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 14),
                          if (_demoOtp != null) ...[
                            Container(
                              padding: const EdgeInsets.all(8),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Demo Preview Note — Driver OTP: $_demoOtp',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF92400E)),
                              ),
                            ),
                          ],
                          CustomTextField(
                            controller: _otpController,
                            label: 'Enter 6-Digit Delivery OTP',
                            hint: '123456',
                            keyboardType: TextInputType.number,
                            prefixIcon: const Icon(Icons.security, color: AppTheme.primaryBlue),
                          ),
                          const SizedBox(height: 14),
                          CustomButton(
                            text: 'Verify OTP & Complete Delivery',
                            icon: Icons.check_circle,
                            isLoading: dispatchService.isLoading,
                            onPressed: _verifyOtp,
                          ),
                        ],
                      )
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepCard({
    required String stepNumber,
    required String title,
    required String description,
    required bool isDone,
    bool isActive = true,
    Widget? child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDone
              ? const Color(0xFF86EFAC)
              : (isActive ? AppTheme.primaryBlue.withOpacity(0.4) : AppTheme.borderSubtle),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: isDone
                      ? const Color(0xFF16A34A)
                      : (isActive ? AppTheme.primaryBlue : const Color(0xFFE2E8F0)),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                        stepNumber,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isActive ? Colors.white : AppTheme.textMuted,
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textMain),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, height: 1.35),
          ),
          if (child != null) child,
        ],
      ),
    );
  }
}
