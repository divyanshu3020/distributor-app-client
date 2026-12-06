import '../../../core/utils/pricing_calculator.dart';

class OrderItemSummary {
  final String productId;
  final String productName;
  final double unitPrice;
  final int unitsPerPackage;
  final int quantityPackages;
  final int quantityUnits;
  final double totalPrice;
  final bool isMadeToOrder;

  const OrderItemSummary({
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.unitsPerPackage,
    required this.quantityPackages,
    required this.quantityUnits,
    required this.totalPrice,
    this.isMadeToOrder = false,
  });

  factory OrderItemSummary.fromJson(Map<String, dynamic> json) {
    return OrderItemSummary(
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ?? 'Catalog Item').toString(),
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
      unitsPerPackage: (json['units_per_package'] as int?) ?? 1,
      quantityPackages: (json['quantity_packages'] as int?) ?? 1,
      quantityUnits: (json['quantity_units'] as int?) ?? 1,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0.0,
      isMadeToOrder: (json['is_made_to_order'] as bool?) ?? false,
    );
  }
}

class AppOrder {
  final String id;
  final String orderNumber;
  final String distributorId;
  final String distributorName;
  final String status; // 'confirmed', 'in_production', 'packing', 'loading', 'dispatched', 'out_for_delivery', 'delivered'
  final double subtotal;
  final String vehicleTierId;
  final String vehicleTierName;
  final double vehicleFare;
  final double taxAmount;
  final double grandTotal;
  final int totalPackages;
  final int totalUnits;
  final bool hasMadeToOrder;
  final DateTime estimatedDispatchDate;
  final String? driverName;
  final String? driverPhone;
  final String? vehicleNumber;
  final String? dispatchNotes;
  final DateTime? deliveredAt;
  final List<OrderItemSummary> items;
  final DateTime createdAt;

  AppOrder({
    required this.id,
    required this.orderNumber,
    required this.distributorId,
    this.distributorName = 'Distributor Partner',
    required this.status,
    required this.subtotal,
    required this.vehicleTierId,
    required this.vehicleTierName,
    required this.vehicleFare,
    required this.taxAmount,
    required this.grandTotal,
    required this.totalPackages,
    required this.totalUnits,
    required this.hasMadeToOrder,
    required this.estimatedDispatchDate,
    this.driverName,
    this.driverPhone,
    this.vehicleNumber,
    this.dispatchNotes,
    this.deliveredAt,
    this.items = const [],
    required this.createdAt,
  });

  bool get isDelivered => status.toLowerCase() == 'delivered';
  bool get isDispatchedOrOut =>
      status.toLowerCase() == 'dispatched' || status.toLowerCase() == 'out_for_delivery';

  AppOrder copyWith({
    String? status,
    String? driverName,
    String? driverPhone,
    String? vehicleNumber,
    String? dispatchNotes,
    DateTime? deliveredAt,
    List<OrderItemSummary>? items,
  }) {
    return AppOrder(
      id: id,
      orderNumber: orderNumber,
      distributorId: distributorId,
      distributorName: distributorName,
      status: status ?? this.status,
      subtotal: subtotal,
      vehicleTierId: vehicleTierId,
      vehicleTierName: vehicleTierName,
      vehicleFare: vehicleFare,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
      totalPackages: totalPackages,
      totalUnits: totalUnits,
      hasMadeToOrder: hasMadeToOrder,
      estimatedDispatchDate: estimatedDispatchDate,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      dispatchNotes: dispatchNotes ?? this.dispatchNotes,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      items: items ?? this.items,
      createdAt: createdAt,
    );
  }

  factory AppOrder.fromJson(Map<String, dynamic> json) {
    final subtotal = (json['subtotal_approx'] as num?)?.toDouble() ?? 0.0;
    final vehicleFare = (json['vehicle_fare_approx'] as num?)?.toDouble() ?? 0.0;
    final pricing = PricingCalculator.compute(subtotal: subtotal, vehicleFare: vehicleFare);

    final distMap = json['distributor'] is Map ? Map<String, dynamic>.from(json['distributor'] as Map) : null;
    final tierMap = json['vehicle_tier'] is Map ? Map<String, dynamic>.from(json['vehicle_tier'] as Map) : null;
    final rawItems = json['order_items'] is List ? (json['order_items'] as List) : const [];

    return AppOrder(
      id: json['id'].toString(),
      orderNumber: json['order_number'] as String? ?? 'PO-${json['id']}',
      distributorId: (json['distributor_id'] ?? '').toString(),
      distributorName: (distMap?['business_name'] ??
              distMap?['full_name'] ??
              json['distributor_name'] ??
              'Distributor Partner')
          .toString(),
      status: json['status'] as String? ?? 'confirmed',
      subtotal: subtotal,
      vehicleTierId: json['vehicle_tier_id'] as String? ?? 'truck',
      vehicleTierName: (tierMap?['name'] ?? json['vehicle_tier_name'] ?? 'Assigned Logistics Carrier').toString(),
      vehicleFare: vehicleFare,
      taxAmount: (json['tax_amount'] as num?)?.toDouble() ?? pricing.taxAmount,
      grandTotal: (json['total_approx'] as num?)?.toDouble() ?? pricing.grandTotal,
      totalPackages: json['total_packages'] as int? ?? 1,
      totalUnits: json['total_units'] as int? ?? 1,
      hasMadeToOrder: json['has_made_to_order'] as bool? ?? false,
      estimatedDispatchDate: json['estimated_dispatch_date'] != null
          ? DateTime.parse(json['estimated_dispatch_date'] as String)
          : DateTime.now().add(const Duration(days: 2)),
      driverName: json['driver_name'] as String?,
      driverPhone: json['driver_phone'] as String?,
      vehicleNumber: json['vehicle_number'] as String?,
      dispatchNotes: json['dispatch_notes'] as String?,
      deliveredAt: json['delivered_at'] != null ? DateTime.parse(json['delivered_at'] as String) : null,
      items: rawItems.map((e) => OrderItemSummary.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}
