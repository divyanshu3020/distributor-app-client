import 'package:flutter/material.dart';

/// Canonical tag types used throughout the app.
/// Every badge/pill subscribes to [TagFactory.config] so the same tag always
/// renders with identical color, icon, border, and typography everywhere.
enum AppTagType {
  // Operational tags
  approx,
  readyStock,
  madeToOrder,
  lowStock,
  dispatchEta,

  // Order lifecycle stages
  pendingQuote,
  confirmed,
  inProduction,
  packing,
  loading,
  dispatched,
  outForDelivery,
  delivered,
  cancelled,
}

class TagConfig {
  final String label;
  final Color background;
  final Color foreground;
  final Color border;
  final IconData icon;

  const TagConfig({
    required this.label,
    required this.background,
    required this.foreground,
    required this.border,
    required this.icon,
  });
}

class TagFactory {
  static const Map<AppTagType, TagConfig> _registry = {
    AppTagType.approx: TagConfig(
      label: 'Approx. Quote',
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF334155),
      border: Color(0xFFCBD5E1),
      icon: Icons.info_outline,
    ),
    AppTagType.readyStock: TagConfig(
      label: 'Ready Stock',
      background: Color(0xFFECFDF5),
      foreground: Color(0xFF065F46),
      border: Color(0xFFA7F3D0),
      icon: Icons.check_circle_outline,
    ),
    AppTagType.madeToOrder: TagConfig(
      label: 'Made-to-Order',
      background: Color(0xFFFFFBEB),
      foreground: Color(0xFFB45309),
      border: Color(0xFFFDE68A),
      icon: Icons.precision_manufacturing_outlined,
    ),
    AppTagType.lowStock: TagConfig(
      label: 'Low Stock',
      background: Color(0xFFFEF2F2),
      foreground: Color(0xFFB91C1C),
      border: Color(0xFFFECACA),
      icon: Icons.warning_amber_rounded,
    ),
    AppTagType.dispatchEta: TagConfig(
      label: 'Dispatch ETA',
      background: Color(0xFFF0FDF4),
      foreground: Color(0xFF166534),
      border: Color(0xFFBBF7D0),
      icon: Icons.event_available_outlined,
    ),
    AppTagType.pendingQuote: TagConfig(
      label: 'Pending Quote',
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF475569),
      border: Color(0xFFCBD5E1),
      icon: Icons.hourglass_empty,
    ),
    AppTagType.confirmed: TagConfig(
      label: 'Confirmed',
      background: Color(0xFFF1F5F9),
      foreground: Color(0xFF0F172A),
      border: Color(0xFFCBD5E1),
      icon: Icons.check_circle_outline,
    ),
    AppTagType.inProduction: TagConfig(
      label: 'In Production',
      background: Color(0xFFFFFBEB),
      foreground: Color(0xFFB45309),
      border: Color(0xFFFDE68A),
      icon: Icons.precision_manufacturing_outlined,
    ),
    AppTagType.packing: TagConfig(
      label: 'Packing',
      background: Color(0xFFEEF2FF),
      foreground: Color(0xFF3730A3),
      border: Color(0xFFC7D2FE),
      icon: Icons.inventory_2_outlined,
    ),
    AppTagType.loading: TagConfig(
      label: 'Loading',
      background: Color(0xFFFFF7ED),
      foreground: Color(0xFFC2410C),
      border: Color(0xFFFED7AA),
      icon: Icons.move_to_inbox_outlined,
    ),
    AppTagType.dispatched: TagConfig(
      label: 'Dispatched',
      background: Color(0xFFEFF6FF),
      foreground: Color(0xFF1D4ED8),
      border: Color(0xFFBFDBFE),
      icon: Icons.local_shipping_outlined,
    ),
    AppTagType.outForDelivery: TagConfig(
      label: 'Out for Delivery',
      background: Color(0xFFECFDF5),
      foreground: Color(0xFF047857),
      border: Color(0xFFA7F3D0),
      icon: Icons.near_me_outlined,
    ),
    AppTagType.delivered: TagConfig(
      label: 'Delivered',
      background: Color(0xFFDCFCE7),
      foreground: Color(0xFF065F46),
      border: Color(0xFF86EFAC),
      icon: Icons.verified_outlined,
    ),
    AppTagType.cancelled: TagConfig(
      label: 'Cancelled',
      background: Color(0xFFFEF2F2),
      foreground: Color(0xFFB91C1C),
      border: Color(0xFFFECACA),
      icon: Icons.cancel_outlined,
    ),
  };

  static TagConfig config(AppTagType type) => _registry[type]!;

  static AppTagType typeFromOrderStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending_quote':
        return AppTagType.pendingQuote;
      case 'confirmed':
        return AppTagType.confirmed;
      case 'in_production':
        return AppTagType.inProduction;
      case 'packing':
        return AppTagType.packing;
      case 'loading':
        return AppTagType.loading;
      case 'dispatched':
        return AppTagType.dispatched;
      case 'out_for_delivery':
        return AppTagType.outForDelivery;
      case 'delivered':
        return AppTagType.delivered;
      case 'cancelled':
        return AppTagType.cancelled;
      default:
        return AppTagType.pendingQuote;
    }
  }

  static Widget build(
    AppTagType type, {
    String? customLabel,
    bool compact = false,
  }) {
    final cfg = config(type);
    return AppTag(
      config: cfg,
      labelOverride: customLabel,
      compact: compact,
    );
  }
}

class AppTag extends StatelessWidget {
  final TagConfig config;
  final String? labelOverride;
  final bool compact;

  const AppTag({
    super.key,
    required this.config,
    this.labelOverride,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: config.background,
        borderRadius: BorderRadius.circular(compact ? 6 : 20),
        border: Border.all(color: config.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(config.icon, size: compact ? 10.5 : 12, color: config.foreground),
          const SizedBox(width: 4),
          Text(
            labelOverride ?? config.label,
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w700,
              color: config.foreground,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
