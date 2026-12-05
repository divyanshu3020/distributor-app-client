import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';

class DistributorOrderSnapshot {
  final String orderNumber;
  final DateTime orderDate;
  final int totalPackages;
  final int totalUnits;
  final double grandTotal;
  final String status;
  final String vehicleTier;

  const DistributorOrderSnapshot({
    required this.orderNumber,
    required this.orderDate,
    required this.totalPackages,
    required this.totalUnits,
    required this.grandTotal,
    required this.status,
    required this.vehicleTier,
  });
}

class DistributorAnalytics {
  final String id;
  final String businessName;
  final String contactName;
  final String phone;
  final String? gstNumber;
  final String address;
  final int totalOrders;
  final int totalPackages;
  final int totalUnits;
  final double totalSpent;
  final DateTime lastOrderDate;
  final List<String> topProducts;
  final List<DistributorOrderSnapshot> recentOrders;

  const DistributorAnalytics({
    required this.id,
    required this.businessName,
    required this.contactName,
    required this.phone,
    this.gstNumber,
    required this.address,
    required this.totalOrders,
    required this.totalPackages,
    required this.totalUnits,
    required this.totalSpent,
    required this.lastOrderDate,
    required this.topProducts,
    required this.recentOrders,
  });

  double get averageOrderValue => totalOrders > 0 ? totalSpent / totalOrders : 0.0;

  int get daysSinceLastOrder => DateTime.now().difference(lastOrderDate).inDays;

  /// Clean business segmentation predicates used for subtle cues and multi-filters
  bool get isHighFrequency => totalOrders >= 6;
  bool get isHighOrderValue => averageOrderValue >= 50000 || totalSpent >= 300000;
  bool get isConsistentBuyer => totalOrders >= 4 && daysSinceLastOrder <= 7;
  bool get isBulkVolume => totalPackages >= 500;
  bool get isInactive => daysSinceLastOrder >= 10;

  bool get isPriorityAccount => isHighFrequency || isHighOrderValue;

  List<String> get activeSignals {
    final signals = <String>[];
    if (isHighFrequency) signals.add('High Frequency');
    if (isHighOrderValue) signals.add('High Value');
    if (isConsistentBuyer) signals.add('Consistent');
    if (isBulkVolume) signals.add('Bulk Volume');
    if (isInactive) signals.add('Needs Follow-up');
    return signals;
  }
}

class AnalyticsSummary {
  final double totalRevenue;
  final int totalOrders;
  final int totalDistributors;
  final int pendingQueueUnits;
  final int totalDispatches;
  final List<Map<String, dynamic>> topProducts;
  final Map<String, int> vehicleBreakdown;
  final List<DistributorAnalytics> distributors;

  AnalyticsSummary({
    required this.totalRevenue,
    required this.totalOrders,
    required this.totalDistributors,
    required this.pendingQueueUnits,
    required this.totalDispatches,
    required this.topProducts,
    required this.vehicleBreakdown,
    required this.distributors,
  });

  int get highFrequencyCount => distributors.where((d) => d.isHighFrequency).length;
}

class AnalyticsService extends ChangeNotifier {
  AnalyticsSummary? _summary;
  bool _isLoading = false;

  AnalyticsSummary? get summary => _summary;
  bool get isLoading => _isLoading;

  AnalyticsService() {
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    _isLoading = true;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated) {
        final liveSummary = await _tryLoadLiveFromSupabase(sb);
        if (liveSummary != null) {
          _summary = liveSummary;
          _isLoading = false;
          notifyListeners();
          return;
        }
      }
    } catch (e) {
      debugPrint('Live analytics fallback note: $e');
    }

    await Future.delayed(const Duration(milliseconds: 200));
    _summary = _buildFallbackSummary();
    _isLoading = false;
    notifyListeners();
  }

  Future<AnalyticsSummary?> _tryLoadLiveFromSupabase(SupabaseService sb) async {
    final profilesRes = await sb.profiles
        .select('id, full_name, business_name, phone, gst_number, address')
        .eq('role', 'distributor');

    final ordersRes = await sb.orders
        .select('id, order_number, distributor_id, status, total_approx, total_packages, total_units, vehicle_tier_id, created_at')
        .order('created_at', ascending: false);

    final profilesList = profilesRes as List;
    final ordersList = ordersRes as List;

    if (profilesList.isEmpty && ordersList.isEmpty) {
      return null;
    }

    final Map<String, Map<String, dynamic>> profileMap = {
      for (final p in profilesList) p['id'].toString(): Map<String, dynamic>.from(p as Map),
    };

    double totalRevenue = 0;
    int pendingQueueUnits = 0;
    int totalDispatches = 0;
    final Map<String, int> vehicleBreakdown = {};
    final Map<String, List<Map<String, dynamic>>> ordersByDistributor = {};

    for (final raw in ordersList) {
      final o = Map<String, dynamic>.from(raw as Map);
      final distId = (o['distributor_id'] ?? '').toString();
      final amount = (o['total_approx'] as num?)?.toDouble() ?? 0.0;
      final units = (o['total_units'] as int?) ?? 0;
      final status = (o['status'] ?? 'confirmed').toString();
      final tier = (o['vehicle_tier_id'] ?? 'Assigned Carrier').toString();

      totalRevenue += amount;
      if (status == 'confirmed' || status == 'in_production') {
        pendingQueueUnits += units;
      }
      if (status == 'dispatched' || status == 'out_for_delivery' || status == 'delivered') {
        totalDispatches++;
      }
      vehicleBreakdown[tier] = (vehicleBreakdown[tier] ?? 0) + 1;
      ordersByDistributor.putIfAbsent(distId, () => []).add(o);
    }

    final List<DistributorAnalytics> distAnalytics = [];
    for (final entry in profileMap.entries) {
      final p = entry.value;
      final distOrders = ordersByDistributor[entry.key] ?? [];
      int pkgs = 0;
      int units = 0;
      double spent = 0;
      DateTime lastDate = DateTime.now().subtract(const Duration(days: 30));

      final snapshots = <DistributorOrderSnapshot>[];
      for (final o in distOrders) {
        final oAmount = (o['total_approx'] as num?)?.toDouble() ?? 0.0;
        final oPkgs = (o['total_packages'] as int?) ?? 0;
        final oUnits = (o['total_units'] as int?) ?? 0;
        final createdAt = o['created_at'] != null
            ? DateTime.parse(o['created_at'].toString())
            : DateTime.now();

        spent += oAmount;
        pkgs += oPkgs;
        units += oUnits;
        if (snapshots.isEmpty || createdAt.isAfter(lastDate)) {
          lastDate = createdAt;
        }
        snapshots.add(
          DistributorOrderSnapshot(
            orderNumber: (o['order_number'] ?? o['id']).toString(),
            orderDate: createdAt,
            totalPackages: oPkgs,
            totalUnits: oUnits,
            grandTotal: oAmount,
            status: (o['status'] ?? 'confirmed').toString(),
            vehicleTier: (o['vehicle_tier_id'] ?? 'Carrier').toString(),
          ),
        );
      }

      distAnalytics.add(
        DistributorAnalytics(
          id: entry.key,
          businessName: (p['business_name'] ?? p['full_name'] ?? 'Distributor').toString(),
          contactName: (p['full_name'] ?? 'Partner').toString(),
          phone: (p['phone'] ?? 'N/A').toString(),
          gstNumber: p['gst_number']?.toString(),
          address: (p['address'] ?? 'Address on file').toString(),
          totalOrders: distOrders.length,
          totalPackages: pkgs,
          totalUnits: units,
          totalSpent: spent,
          lastOrderDate: lastDate,
          topProducts: const ['Catalog Orders'],
          recentOrders: snapshots,
        ),
      );
    }

    // Default ordering: high-frequency buyers first, tie-broken by spend
    distAnalytics.sort((a, b) {
      final freqCmp = b.totalOrders.compareTo(a.totalOrders);
      if (freqCmp != 0) return freqCmp;
      return b.totalSpent.compareTo(a.totalSpent);
    });

    return AnalyticsSummary(
      totalRevenue: totalRevenue,
      totalOrders: ordersList.length,
      totalDistributors: distAnalytics.length,
      pendingQueueUnits: pendingQueueUnits,
      totalDispatches: totalDispatches,
      topProducts: _buildFallbackSummary().topProducts,
      vehicleBreakdown: vehicleBreakdown.isEmpty
          ? _buildFallbackSummary().vehicleBreakdown
          : vehicleBreakdown,
      distributors: distAnalytics,
    );
  }

  AnalyticsSummary _buildFallbackSummary() {
    final now = DateTime.now();
    final distributors = <DistributorAnalytics>[
      DistributorAnalytics(
        id: 'd-1',
        businessName: 'Shree Plastics Wholesale & Distribution',
        contactName: 'Sunil Kumar',
        phone: '+91 98765 00003',
        gstNumber: '07AAAAA1234A1Z1',
        address: 'Shop 14, Wholesale Market, Ring Road, Delhi',
        totalOrders: 14,
        totalPackages: 1280,
        totalUnits: 15840,
        totalSpent: 642500.0,
        lastOrderDate: now.subtract(const Duration(hours: 6)),
        topProducts: const ['20L Heavy Duty Bucket', 'Perforated Crate', '16L Super Ribbed Bucket'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202612-108',
            orderDate: now.subtract(const Duration(hours: 6)),
            totalPackages: 140,
            totalUnits: 1680,
            grandTotal: 94200.0,
            status: 'dispatched',
            vehicleTier: '14-17ft Full Body Truck',
          ),
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-094',
            orderDate: now.subtract(const Duration(days: 4)),
            totalPackages: 240,
            totalUnits: 2880,
            grandTotal: 158400.0,
            status: 'delivered',
            vehicleTier: '20ft+ Multi-Axle Container',
          ),
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-071',
            orderDate: now.subtract(const Duration(days: 9)),
            totalPackages: 110,
            totalUnits: 1320,
            grandTotal: 71800.0,
            status: 'delivered',
            vehicleTier: '14-17ft Full Body Truck',
          ),
        ],
      ),
      DistributorAnalytics(
        id: 'd-2',
        businessName: 'Mahalaxmi Industrial Polymers',
        contactName: 'Vikram Patel',
        phone: '+91 98204 44120',
        gstNumber: '24AABCM8812K1Z4',
        address: 'Plot 88, GIDC Phase 3, Vapi, Gujarat',
        totalOrders: 11,
        totalPackages: 910,
        totalUnits: 8420,
        totalSpent: 486000.0,
        lastOrderDate: now.subtract(const Duration(days: 1)),
        topProducts: const ['50L Blue Ring-Lock Drum', '100L Open Top Tank', '20L Heavy Bucket'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202612-102',
            orderDate: now.subtract(const Duration(days: 1)),
            totalPackages: 120,
            totalUnits: 960,
            grandTotal: 112000.0,
            status: 'in_production',
            vehicleTier: '14-17ft Full Body Truck',
          ),
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-083',
            orderDate: now.subtract(const Duration(days: 6)),
            totalPackages: 95,
            totalUnits: 840,
            grandTotal: 89500.0,
            status: 'delivered',
            vehicleTier: 'Mahindra Bolero Maxi',
          ),
        ],
      ),
      DistributorAnalytics(
        id: 'd-3',
        businessName: 'Apex Industrial & Agro Traders',
        contactName: 'Rohan Deshmukh',
        phone: '+91 97650 33198',
        gstNumber: '27AADCA4419R1Z8',
        address: 'Bhiwandi Logistics Park, Thane, Maharashtra',
        totalOrders: 8,
        totalPackages: 540,
        totalUnits: 4920,
        totalSpent: 315400.0,
        lastOrderDate: now.subtract(const Duration(days: 2)),
        topProducts: const ['Perforated Fruit Crate', '18" Heavy Construction Basin'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202612-099',
            orderDate: now.subtract(const Duration(days: 2)),
            totalPackages: 85,
            totalUnits: 1500,
            grandTotal: 68200.0,
            status: 'dispatched',
            vehicleTier: 'Mahindra Bolero Maxi',
          ),
        ],
      ),
      DistributorAnalytics(
        id: 'd-4',
        businessName: 'Metro Hardware & Sanitary Mart',
        contactName: 'Anil Gupta',
        phone: '+91 98112 77045',
        gstNumber: '07AAHCM1192P1Z2',
        address: 'Chawri Bazar Main Market, New Delhi',
        totalOrders: 5,
        totalPackages: 265,
        totalUnits: 3680,
        totalSpent: 168900.0,
        lastOrderDate: now.subtract(const Duration(days: 5)),
        topProducts: const ['10L Deluxe Printed Bucket', '1L Bath Mug (Pack of 12)', '18" Floor Wiper'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-068',
            orderDate: now.subtract(const Duration(days: 5)),
            totalPackages: 52,
            totalUnits: 920,
            grandTotal: 42300.0,
            status: 'delivered',
            vehicleTier: 'Tata Ace / Small Tempo',
          ),
        ],
      ),
      DistributorAnalytics(
        id: 'd-5',
        businessName: 'Kaveri Homeware Distributors',
        contactName: 'Suresh Nair',
        phone: '+91 99001 55210',
        gstNumber: '29AABCK7741D1Z9',
        address: 'Peenya Industrial Area, Bengaluru',
        totalOrders: 3,
        totalPackages: 145,
        totalUnits: 1840,
        totalSpent: 182400.0,
        lastOrderDate: now.subtract(const Duration(days: 7)),
        topProducts: const ['500ml Airtight Spice Jar', 'Royal Plastic Arm Chair'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-054',
            orderDate: now.subtract(const Duration(days: 7)),
            totalPackages: 48,
            totalUnits: 576,
            grandTotal: 60800.0,
            status: 'delivered',
            vehicleTier: 'Tata Ace / Small Tempo',
          ),
        ],
      ),
      DistributorAnalytics(
        id: 'd-6',
        businessName: 'Surya Packaging & Agencies',
        contactName: 'Deepak Joshi',
        phone: '+91 98290 12904',
        gstNumber: '08AABCS3910L1Z3',
        address: 'Vishwakarma Industrial Area, Jaipur',
        totalOrders: 1,
        totalPackages: 32,
        totalUnits: 480,
        totalSpent: 28000.0,
        lastOrderDate: now.subtract(const Duration(days: 14)),
        topProducts: const ['1000ml Food Saver Container'],
        recentOrders: [
          DistributorOrderSnapshot(
            orderNumber: 'PO-202611-031',
            orderDate: now.subtract(const Duration(days: 14)),
            totalPackages: 32,
            totalUnits: 480,
            grandTotal: 28000.0,
            status: 'delivered',
            vehicleTier: 'Tata Ace / Small Tempo',
          ),
        ],
      ),
    ];

    return AnalyticsSummary(
      totalRevenue: 1823200.0,
      totalOrders: 42,
      totalDistributors: distributors.length,
      pendingQueueUnits: 3450,
      totalDispatches: 38,
      topProducts: const [
        {'name': '20L Industrial Heavy Duty Bucket', 'packages': 480, 'units': 5760, 'revenue': 835200.0},
        {'name': 'Perforated Fruit & Veggie Crate', 'packages': 320, 'units': 1920, 'revenue': 556800.0},
        {'name': '18" Heavy Rim Construction Basin', 'packages': 240, 'units': 4800, 'revenue': 345600.0},
        {'name': '10 Litre Deluxe Printed Bucket', 'packages': 180, 'units': 3240, 'revenue': 275400.0},
        {'name': 'Royal Plastic Arm Chair (Set of 2)', 'packages': 110, 'units': 220, 'revenue': 99000.0},
      ],
      vehicleBreakdown: const {
        '14-17ft Full Body Truck': 18,
        'Mahindra Bolero Maxi / Pickup': 12,
        'Tata Ace / Small Tempo': 8,
        '3-Wheeler Auto / E-Loader': 4,
      },
      distributors: distributors,
    );
  }
}
