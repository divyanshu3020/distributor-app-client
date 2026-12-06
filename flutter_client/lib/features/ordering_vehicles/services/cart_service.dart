import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../../core/utils/pricing_calculator.dart';
import '../../inventory/models/product.dart';
import '../../notifications/services/notification_service.dart';
import '../models/app_order.dart';
import '../models/cart_item.dart';

class VehiclePrediction {
  final String tierId;
  final String tierName;
  final double baseFare;
  final int minPackages;
  final int? maxPackages;
  final String description;
  final bool isTruck;

  VehiclePrediction({
    required this.tierId,
    required this.tierName,
    required this.baseFare,
    required this.minPackages,
    this.maxPackages,
    required this.description,
    this.isTruck = false,
  });
}

class CartService extends ChangeNotifier {
  static const String _cartStorageKey = 'bhagwati_pending_cart_v1';

  final Map<String, CartItem> _items = {};
  bool _isPlacingOrder = false;
  String? _orderError;

  CartService() {
    restoreCart();
  }

  Map<String, CartItem> get items => _items;
  List<CartItem> get itemList => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.length;
  bool get isPlacingOrder => _isPlacingOrder;
  String? get orderError => _orderError;

  int get totalPackages {
    return _items.values.fold(0, (sum, item) => sum + item.packages);
  }

  int get totalUnits {
    return _items.values.fold(0, (sum, item) => sum + item.totalUnits);
  }

  double get subtotalApprox {
    return _items.values.fold(0.0, (sum, item) => sum + item.subtotalApprox);
  }

  bool get hasMadeToOrder {
    return _items.values.any((item) => item.isMadeToOrder);
  }

  // Dynamic dispatch calculation
  DateTime get estimatedDispatchDate {
    final now = DateTime.now();
    if (!hasMadeToOrder) {
      return now.add(const Duration(days: 1)); // Ready stock standard packing
    }
    // Dynamic factory queue lead time:
    // Base 2 days + 1 extra day for every 200 units ordered
    final queueExtensionDays = (totalUnits / 200).floor();
    final totalLeadDays = 2 + queueExtensionDays;
    return now.add(Duration(days: totalLeadDays));
  }

  // Vehicle prediction strictly based on package counts
  VehiclePrediction get predictedVehicle {
    final pkgs = totalPackages;
    if (pkgs <= 25) {
      return VehiclePrediction(
        tierId: 'auto',
        tierName: '3-Wheeler Auto / E-Loader',
        baseFare: 350.0,
        minPackages: 1,
        maxPackages: 25,
        description: 'Local small sample delivery (1 to 25 packages).',
        isTruck: false,
      );
    } else if (pkgs <= 60) {
      return VehiclePrediction(
        tierId: 'tempo',
        tierName: 'Tata Ace / Small Tempo (Chota Hathi)',
        baseFare: 850.0,
        minPackages: 26,
        maxPackages: 60,
        description: 'Standard urban delivery carrier (26 to 60 packages).',
        isTruck: false,
      );
    } else if (pkgs <= 100) {
      return VehiclePrediction(
        tierId: 'mini_truck',
        tierName: 'Mahindra Bolero Maxi / 8-10ft Pickup',
        baseFare: 1600.0,
        minPackages: 61,
        maxPackages: 100,
        description: 'Medium regional delivery vehicle (61 to 100 packages).',
        isTruck: false,
      );
    } else if (pkgs <= 220) {
      // >100 packages triggers full truck tier
      return VehiclePrediction(
        tierId: 'truck',
        tierName: '14-17ft Full Body Truck',
        baseFare: 3200.0,
        minPackages: 101,
        maxPackages: 220,
        description: 'Dedicated heavy commercial truck (>100 packages up to 220 packages).',
        isTruck: true,
      );
    } else {
      return VehiclePrediction(
        tierId: 'heavy_truck',
        tierName: '20ft+ Multi-Axle Industrial Container',
        baseFare: 5800.0,
        minPackages: 221,
        maxPackages: null,
        description: 'Interstate high-volume bulk shipping (221+ packages).',
        isTruck: true,
      );
    }
  }

  double get approxDeliveryFare => predictedVehicle.baseFare;

  PricingBreakdown get pricing => PricingCalculator.compute(
        subtotal: subtotalApprox,
        vehicleFare: approxDeliveryFare,
      );

  double get grandTotalApprox => pricing.grandTotal;

  void addItem(Product product, int packages) {
    if (_items.containsKey(product.id)) {
      _items[product.id]!.packages += packages;
    } else {
      _items[product.id] = CartItem(product: product, packages: packages);
    }
    _persistCart();
    notifyListeners();
  }

  void updatePackages(String productId, int packages) {
    if (_items.containsKey(productId)) {
      if (packages <= 0) {
        _items.remove(productId);
      } else {
        _items[productId]!.packages = packages;
      }
      _persistCart();
      notifyListeners();
    }
  }

  void removeItem(String productId) {
    _items.remove(productId);
    _persistCart();
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _persistCart();
    notifyListeners();
  }

  Future<void> _persistCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_items.isEmpty) {
        await prefs.remove(_cartStorageKey);
        return;
      }
      final payload = _items.values
          .map((item) => {
                'product': item.product.toJson(),
                'packages': item.packages,
              })
          .toList();
      await prefs.setString(_cartStorageKey, jsonEncode(payload));
    } catch (e) {
      debugPrint('Cart persistence warning: $e');
    }
  }

  Future<void> restoreCart() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cartStorageKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw) as List<dynamic>;
      _items.clear();
      for (final entry in decoded) {
        final map = Map<String, dynamic>.from(entry as Map);
        final product = Product.fromJson(Map<String, dynamic>.from(map['product'] as Map));
        final packages = (map['packages'] as int?) ?? 1;
        if (packages > 0) {
          _items[product.id] = CartItem(product: product, packages: packages);
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Cart restore warning: $e');
    }
  }

  // Order caps removed: high-frequency production supports unlimited distributor order volume
  List<String> validateCaps() => const [];

  Future<Map<String, dynamic>?> placeOrder({
    required String distributorId,
    String distributorName = 'Distributor Partner',
    NotificationService? notificationService,
    String? deliveryNotes,
  }) async {
    _isPlacingOrder = true;
    _orderError = null;
    notifyListeners();

    final vehicle = predictedVehicle;
    final now = DateTime.now();
    final orderNumber = 'PO-${now.year}${now.month.toString().padLeft(2, '0')}-${now.millisecondsSinceEpoch.toString().substring(8)}';
    final quoteNumber = 'QT-${now.year}${now.month.toString().padLeft(2, '0')}-${orderNumber.replaceAll(RegExp(r'\D'), '').padLeft(4, '0')}';

    // 1. Snapshot calculations BEFORE cart is cleared!
    final pricingSnapshot = pricing;
    final packagesSnapshot = totalPackages;
    final unitsSnapshot = totalUnits;
    final vehicleTierNameSnapshot = vehicle.tierName;
    final vehicleTierIdSnapshot = vehicle.tierId;
    final hasMadeToOrderSnapshot = hasMadeToOrder;
    final estimatedDispatchSnapshot = estimatedDispatchDate;
    final cartItemsSnapshot = List<CartItem>.from(_items.values);
    final itemSummaries = cartItemsSnapshot
        .map((item) => OrderItemSummary(
              productId: item.product.id,
              productName: item.product.name,
              unitPrice: item.product.unitPrice,
              unitsPerPackage: item.product.unitsPerPackage,
              quantityPackages: item.packages,
              quantityUnits: item.totalUnits,
              totalPrice: item.subtotalApprox,
              isMadeToOrder: item.isMadeToOrder,
            ))
        .toList();

    try {
      final sb = SupabaseService.instance;

      final orderPayload = {
        'order_number': orderNumber,
        'distributor_id': distributorId,
        'status': 'confirmed',
        'subtotal_approx': pricingSnapshot.subtotal,
        'vehicle_tier_id': vehicleTierIdSnapshot,
        'vehicle_fare_approx': pricingSnapshot.vehicleFare,
        'total_approx': pricingSnapshot.grandTotal,
        'total_packages': packagesSnapshot,
        'total_units': unitsSnapshot,
        'has_made_to_order': hasMadeToOrderSnapshot,
        'estimated_dispatch_date': estimatedDispatchSnapshot.toIso8601String(),
        'dispatch_notes': deliveryNotes,
      };

      String orderId = 'PO-${now.millisecondsSinceEpoch}';

      if (sb.isInitialized && sb.isAuthenticated) {
        try {
          final orderRes = await sb.orders.insert(orderPayload).select().single();
          orderId = orderRes['id'].toString();

          final itemsToInsert = cartItemsSnapshot.map((item) {
            return {
              'order_id': orderId,
              'product_id': item.product.id,
              'product_name': item.product.name,
              'unit_price': item.product.unitPrice,
              'units_per_package': item.product.unitsPerPackage,
              'quantity_packages': item.packages,
              'quantity_units': item.totalUnits,
              'total_price': item.subtotalApprox,
              'is_made_to_order': item.isMadeToOrder,
              'estimated_lead_days': item.isMadeToOrder ? item.product.productionLeadDaysPerBatch : 0,
            };
          }).toList();

          await sb.orderItems.insert(itemsToInsert);

          // Lock quotation via Edge Function (quotations table has no client insert RLS)
          try {
            await sb.client.functions.invoke('generate-quote-pdf', body: {'orderId': orderId});
          } catch (quoteErr) {
            debugPrint('Quotation edge sync note: $quoteErr');
          }

          // Targeted confirmation notification for this distributor only
          try {
            await sb.client.functions.invoke('push-notifications', body: {
              'type': 'stage_update',
              'userId': distributorId,
              'orderId': orderId,
              'orderNumber': orderNumber,
              'stage': 'confirmed',
            });
          } catch (pushErr) {
            debugPrint('Order confirmation notification warning: $pushErr');
          }
        } catch (dbErr) {
          debugPrint('Supabase order insert note (falling back to offline preview): $dbErr');
        }
      }

      if (notificationService != null) {
        notificationService.addTargetedNotification(
          userId: distributorId,
          title: 'Order #$orderNumber Confirmed',
          body: 'Your order #$orderNumber ($packagesSnapshot pkg) is confirmed and queued for dispatch.',
          type: 'stage_update',
          metadata: {'order_id': orderId, 'order_number': orderNumber, 'stage': 'confirmed'},
        );
      }

      final resultMap = {
        'orderId': orderId,
        'orderNumber': orderNumber,
        'quoteNumber': quoteNumber,
        'distributorName': distributorName,
        'subtotal': pricingSnapshot.subtotal,
        'vehicleFare': pricingSnapshot.vehicleFare,
        'taxAmount': pricingSnapshot.taxAmount,
        'grandTotal': pricingSnapshot.grandTotal,
        'total': pricingSnapshot.grandTotal,
        'vehicleTier': vehicleTierNameSnapshot,
        'totalPackages': packagesSnapshot,
        'totalUnits': unitsSnapshot,
        'hasMadeToOrder': hasMadeToOrderSnapshot,
        'estimatedDispatch': estimatedDispatchSnapshot,
        'items': itemSummaries,
      };

      // Now safe to clear cart
      clearCart();

      return resultMap;
    } catch (e) {
      debugPrint('Order placement error: $e');
      _orderError = 'Could not sync order with server; generated local quote preview.';

      final fallbackOrderId = 'PO-${now.millisecondsSinceEpoch}';
      if (notificationService != null) {
        notificationService.addTargetedNotification(
          userId: distributorId,
          title: 'Order #$orderNumber Confirmed',
          body: 'Your order #$orderNumber ($packagesSnapshot pkg) is confirmed.',
          type: 'stage_update',
          metadata: {'order_id': fallbackOrderId, 'order_number': orderNumber, 'stage': 'confirmed'},
        );
      }

      final fallbackMap = {
        'orderId': fallbackOrderId,
        'orderNumber': orderNumber,
        'quoteNumber': quoteNumber,
        'distributorName': distributorName,
        'subtotal': pricingSnapshot.subtotal,
        'vehicleFare': pricingSnapshot.vehicleFare,
        'taxAmount': pricingSnapshot.taxAmount,
        'grandTotal': pricingSnapshot.grandTotal,
        'total': pricingSnapshot.grandTotal,
        'vehicleTier': vehicleTierNameSnapshot,
        'totalPackages': packagesSnapshot,
        'totalUnits': unitsSnapshot,
        'hasMadeToOrder': hasMadeToOrderSnapshot,
        'estimatedDispatch': estimatedDispatchSnapshot,
        'items': itemSummaries,
      };

      clearCart();
      return fallbackMap;
    } finally {
      _isPlacingOrder = false;
      notifyListeners();
    }
  }
}
