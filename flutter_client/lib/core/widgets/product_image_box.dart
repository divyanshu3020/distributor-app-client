import 'package:flutter/material.dart';

class ProductMediaHelpers {
  static IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Buckets & Mugs':
        return Icons.water_drop_outlined;
      case 'Basins & Tubs':
        return Icons.bathtub_outlined;
      case 'Industrial Storage':
        return Icons.inventory_2_outlined;
      case 'Industrial Crates':
        return Icons.all_inbox_outlined;
      case 'Dustbins':
        return Icons.delete_outline;
      case 'Furniture':
        return Icons.chair_outlined;
      case 'Kitchen Storage':
        return Icons.kitchen_outlined;
      case 'Household Accessories':
        return Icons.home_repair_service_outlined;
      case 'Packaging & Caps':
        return Icons.local_drink_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  static Color getCategoryColor(String category) {
    switch (category) {
      case 'Buckets & Mugs':
        return const Color(0xFFE0F2FE);
      case 'Basins & Tubs':
        return const Color(0xFFE0E7FF);
      case 'Industrial Storage':
        return const Color(0xFFFEF3C7);
      case 'Industrial Crates':
        return const Color(0xFFDCFCE7);
      case 'Dustbins':
        return const Color(0xFFFEE2E2);
      case 'Furniture':
        return const Color(0xFFF3E8FF);
      case 'Kitchen Storage':
        return const Color(0xFFFFEDD5);
      default:
        return const Color(0xFFF1F5F9);
    }
  }
}

class ProductImageBox extends StatelessWidget {
  final String? imageUrl;
  final String category;
  final double iconSize;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const ProductImageBox({
    super.key,
    required this.imageUrl,
    required this.category,
    this.iconSize = 44,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final bg = ProductMediaHelpers.getCategoryColor(category).withOpacity(0.4);
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;

    Widget fallback() => Container(
          color: bg,
          alignment: Alignment.center,
          child: Icon(
            ProductMediaHelpers.getCategoryIcon(category),
            size: iconSize,
            color: const Color(0xFF475569),
          ),
        );

    final content = !hasUrl
        ? fallback()
        : Image.network(
            imageUrl!.trim(),
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                color: bg,
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
            errorBuilder: (_, __, ___) => fallback(),
          );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }
}
