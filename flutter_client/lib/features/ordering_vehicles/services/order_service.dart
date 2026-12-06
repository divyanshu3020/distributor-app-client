import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/utils/error_mapper.dart';
import '../../notifications/services/notification_service.dart';
import '../models/app_order.dart';

class OrderService extends ChangeNotifier {
  final List<AppOrder> _orders = [];
  bool _isLoading = false;
  String? _error;

  OrderService() {
    _seedDemoOrders();
  }

  List<AppOrder> get allOrders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<AppOrder> ordersForDistributor(String distributorId) {
    return _orders.where((o) => o.distributorId == distributorId).toList();
  }

  List<AppOrder> activeOrdersForDistributor(String distributorId) {
    return _orders.where((o) => o.distributorId == distributorId && !o.isDelivered).toList();
  }

  List<AppOrder> historyOrdersForDistributor(String distributorId) {
    return _orders.where((o) => o.distributorId == distributorId && o.isDelivered).toList();
  }

  /// Pipeline orders visible to Staff & Super Admin in the Orders tab (not yet delivered)
  List<AppOrder> get pipelineOrders =>
      _orders.where((o) => !o.isDelivered).toList();

  /// Active dispatches currently in transit (dispatched or out_for_delivery)
  List<AppOrder> get activeDispatches =>
      _orders.where((o) => o.isDispatchedOrOut).toList();

  /// Completed deliveries
  List<AppOrder> get deliveredDispatches =>
      _orders.where((o) => o.isDelivered).toList();

  void _seedDemoOrders() {
    if (_orders.isNotEmpty) return;
    final now = DateTime.now();

    _orders.addAll([
      AppOrder(
        id: 'ord-demo-003',
        orderNumber: 'PO-202612-003',
        distributorId: '00000000-0000-0000-0000-000000000003',
        distributorName: 'Shree Plastics Wholesale & Distribution',
        status: 'dispatched',
        subtotal: 42500.00,
        vehicleTierId: 'tempo',
        vehicleTierName: 'Tata Ace / Small Tempo (Chota Hathi)',
        vehicleFare: 850.00,
        taxAmount: 7803.00,
        grandTotal: 51153.00,
        totalPackages: 48,
        totalUnits: 1200,
        hasMadeToOrder: false,
        estimatedDispatchDate: now.add(const Duration(hours: 6)),
        driverName: 'Ramesh Yadav',
        driverPhone: '+91 98111 22334',
        vehicleNumber: 'MH 04 GD 4521',
        dispatchNotes: 'Loaded at Dispatch Bay 2. Fragile crates stacked top.',
        items: const [
          OrderItemSummary(
            productId: 'prod-1',
            productName: 'HDPE Container 5L (Natural)',
            unitPrice: 42.50,
            unitsPerPackage: 25,
            quantityPackages: 30,
            quantityUnits: 750,
            totalPrice: 31875.0,
          ),
          OrderItemSummary(
            productId: 'prod-2',
            productName: 'Heavy Duty Crate 400x300',
            unitPrice: 23.61,
            unitsPerPackage: 25,
            quantityPackages: 18,
            quantityUnits: 450,
            totalPrice: 10625.0,
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 18)),
      ),
      AppOrder(
        id: 'ord-demo-002',
        orderNumber: 'PO-202612-002',
        distributorId: '00000000-0000-0000-0000-000000000004',
        distributorName: 'Metro Hardware & Packaging Supply',
        status: 'packing',
        subtotal: 68400.00,
        vehicleTierId: 'mini_truck',
        vehicleTierName: 'Mahindra Bolero Maxi / 8-10ft Pickup',
        vehicleFare: 1600.00,
        taxAmount: 12600.00,
        grandTotal: 82600.00,
        totalPackages: 85,
        totalUnits: 2125,
        hasMadeToOrder: true,
        estimatedDispatchDate: now.add(const Duration(days: 1)),
        items: const [
          OrderItemSummary(
            productId: 'prod-3',
            productName: 'Industrial Jerry Can 20L (Blue)',
            unitPrice: 136.80,
            unitsPerPackage: 10,
            quantityPackages: 50,
            quantityUnits: 500,
            totalPrice: 68400.0,
            isMadeToOrder: true,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
      ),
      AppOrder(
        id: 'ord-demo-001',
        orderNumber: 'PO-202612-001',
        distributorId: '00000000-0000-0000-0000-000000000003',
        distributorName: 'Shree Plastics Wholesale & Distribution',
        status: 'confirmed',
        subtotal: 28000.00,
        vehicleTierId: 'auto',
        vehicleTierName: '3-Wheeler Auto / E-Loader',
        vehicleFare: 350.00,
        taxAmount: 5103.00,
        grandTotal: 33453.00,
        totalPackages: 22,
        totalUnits: 550,
        hasMadeToOrder: false,
        estimatedDispatchDate: now.add(const Duration(days: 1, hours: 4)),
        items: const [
          OrderItemSummary(
            productId: 'prod-1',
            productName: 'PP Food Grade Box 1000ml',
            unitPrice: 50.91,
            unitsPerPackage: 25,
            quantityPackages: 22,
            quantityUnits: 550,
            totalPrice: 28000.0,
          ),
        ],
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppOrder(
        id: 'ord-demo-098',
        orderNumber: 'PO-202611-098',
        distributorId: '00000000-0000-0000-0000-000000000003',
        distributorName: 'Shree Plastics Wholesale & Distribution',
        status: 'delivered',
        subtotal: 92400.00,
        vehicleTierId: 'truck',
        vehicleTierName: '14-17ft Full Body Truck',
        vehicleFare: 3200.00,
        taxAmount: 17208.00,
        grandTotal: 112808.00,
        totalPackages: 140,
        totalUnits: 3500,
        hasMadeToOrder: false,
        estimatedDispatchDate: now.subtract(const Duration(days: 4)),
        driverName: 'Suresh Patil',
        driverPhone: '+91 98222 33445',
        vehicleNumber: 'MH 04 AB 1190',
        dispatchNotes: 'Signed off at Main Godown Gate.',
        deliveredAt: now.subtract(const Duration(days: 4)),
        items: const [
          OrderItemSummary(
            productId: 'prod-4',
            productName: 'PET Preform Bottle 1L',
            unitPrice: 26.40,
            unitsPerPackage: 25,
            quantityPackages: 140,
            quantityUnits: 3500,
            totalPrice: 92400.0,
          ),
        ],
        createdAt: now.subtract(const Duration(days: 6)),
      ),
    ]);
  }

  Future<void> loadOrders({required String role, required String userId}) async {
    final sb = SupabaseService.instance;
    if (!sb.isInitialized || !sb.isAuthenticated) {
      // Demo preview mode uses shared local cross-role state
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      dynamic query = sb.orders.select(
        '*, distributor:profiles!distributor_id(business_name, full_name), vehicle_tier:vehicle_tiers!vehicle_tier_id(name), order_items(*)',
      );

      if (role == 'distributor') {
        query = query.eq('distributor_id', userId);
      }

      final response = await query.order('created_at', ascending: false);
      final rows = (response as List).map((e) => AppOrder.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      _orders
        ..clear()
        ..addAll(rows);
    } catch (e) {
      debugPrint('OrderService loadOrders error: $e');
      _error = ErrorMapper.mapOrderError(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void registerNewOrder(AppOrder order) {
    _orders.removeWhere((o) => o.id == order.id || o.orderNumber == order.orderNumber);
    _orders.insert(0, order);
    notifyListeners();
  }

  Future<bool> advanceStatus({
    required String orderId,
    required String newStatus,
    NotificationService? notificationService,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = _orders[idx];
    _error = null;

    final sb = SupabaseService.instance;
    if (sb.isInitialized && sb.isAuthenticated) {
      try {
        await sb.orders.update({'status': newStatus}).eq('id', orderId);
        try {
          await sb.client.functions.invoke('push-notifications', body: {
            'type': 'stage_update',
            'userId': order.distributorId,
            'orderId': order.id,
            'orderNumber': order.orderNumber,
            'stage': newStatus,
          });
        } catch (pushErr) {
          debugPrint('Stage push notification warning: $pushErr');
        }
      } catch (e) {
        debugPrint('OrderService advanceStatus error: $e');
        _error = ErrorMapper.mapOrderError(e);
        notifyListeners();
        return false;
      }
    }

    _orders[idx] = order.copyWith(status: newStatus);

    if (notificationService != null) {
      final stageLabel = _friendlyStageLabel(newStatus);
      notificationService.addTargetedNotification(
        userId: order.distributorId,
        title: 'Order #${order.orderNumber} Update',
        body: 'Your order #${order.orderNumber} is now in $stageLabel stage.',
        type: 'stage_update',
        metadata: {'order_id': order.id, 'order_number': order.orderNumber, 'stage': newStatus},
      );
    }

    notifyListeners();
    return true;
  }

  Future<bool> dispatchOrder({
    required String orderId,
    required String driverName,
    required String driverPhone,
    required String vehicleNumber,
    required DateTime expectedArrival,
    String? dispatchNotes,
    NotificationService? notificationService,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return false;
    final order = _orders[idx];
    _error = null;

    final sb = SupabaseService.instance;
    if (sb.isInitialized && sb.isAuthenticated) {
      try {
        await sb.orders.update({
          'status': 'dispatched',
          'driver_name': driverName,
          'driver_phone': driverPhone,
          'vehicle_number': vehicleNumber,
          'expected_arrival': expectedArrival.toIso8601String(),
          if (dispatchNotes != null && dispatchNotes.trim().isNotEmpty)
            'dispatch_notes': dispatchNotes.trim(),
        }).eq('id', orderId);

        try {
          await sb.client.functions.invoke('push-notifications', body: {
            'type': 'stage_update',
            'userId': order.distributorId,
            'orderId': order.id,
            'orderNumber': order.orderNumber,
            'stage': 'dispatched',
            'driverName': driverName,
            'driverPhone': driverPhone,
            'vehicleNumber': vehicleNumber,
          });
        } catch (pushErr) {
          debugPrint('Dispatch push notification warning: $pushErr');
        }
      } catch (e) {
        debugPrint('OrderService dispatchOrder error: $e');
        _error = ErrorMapper.mapOrderError(e);
        notifyListeners();
        return false;
      }
    }

    _orders[idx] = order.copyWith(
      status: 'dispatched',
      driverName: driverName,
      driverPhone: driverPhone,
      vehicleNumber: vehicleNumber,
      dispatchNotes: (dispatchNotes != null && dispatchNotes.trim().isNotEmpty)
          ? dispatchNotes.trim()
          : order.dispatchNotes,
    );

    if (notificationService != null) {
      notificationService.addTargetedNotification(
        userId: order.distributorId,
        title: 'Order #${order.orderNumber} Dispatched',
        body: 'Vehicle $vehicleNumber (Driver: $driverName, $driverPhone) has left for delivery.',
        type: 'stage_update',
        metadata: {
          'order_id': order.id,
          'order_number': order.orderNumber,
          'stage': 'dispatched',
        },
      );
    }

    notifyListeners();
    return true;
  }

  void markOtpSent(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _orders[idx] = _orders[idx].copyWith(status: 'out_for_delivery');
      notifyListeners();
    }
  }

  void markDelivered(
    String orderId, {
    NotificationService? notificationService,
  }) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final order = _orders[idx];
    _orders[idx] = order.copyWith(
      status: 'delivered',
      deliveredAt: DateTime.now(),
    );

    if (notificationService != null) {
      notificationService.addTargetedNotification(
        userId: order.distributorId,
        title: 'Order #${order.orderNumber} Delivered',
        body: 'OTP handshake completed. Order #${order.orderNumber} has been moved to your Order History.',
        type: 'stage_update',
        metadata: {'order_id': order.id, 'order_number': order.orderNumber, 'stage': 'delivered'},
      );
    }

    notifyListeners();
  }

  Future<bool> deleteOrder({
    required String orderId,
    required bool isSuperAdmin,
  }) async {
    if (!isSuperAdmin) {
      _error = 'Only Super Admin can delete orders.';
      notifyListeners();
      return false;
    }

    _error = null;
    final sb = SupabaseService.instance;
    if (sb.isInitialized && sb.isAuthenticated) {
      try {
        await sb.orders.delete().eq('id', orderId);
      } catch (e) {
        debugPrint('OrderService deleteOrder error: $e');
        _error = ErrorMapper.mapOrderError(e);
        notifyListeners();
        return false;
      }
    }

    _orders.removeWhere((o) => o.id == orderId);
    notifyListeners();
    return true;
  }

  String _friendlyStageLabel(String stage) {
    switch (stage.toLowerCase()) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'in_production':
        return 'Production';
      case 'packing':
        return 'Packaging';
      case 'loading':
        return 'Loading';
      case 'dispatched':
        return 'Dispatched';
      case 'out_for_delivery':
        return 'Out for Delivery';
      case 'delivered':
        return 'Delivered';
      default:
        return stage;
    }
  }
}
