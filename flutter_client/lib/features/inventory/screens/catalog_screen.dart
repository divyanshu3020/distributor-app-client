import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/product_image_box.dart';
import '../../../core/widgets/tag_factory.dart';
import '../../../core/widgets/top_toast.dart';
import '../../ordering_vehicles/screens/cart_screen.dart';
import '../../ordering_vehicles/services/cart_service.dart';
import '../models/product.dart';
import '../services/inventory_service.dart';

class CatalogScreen extends StatefulWidget {
  final VoidCallback? onOpenCart;

  const CatalogScreen({
    super.key,
    this.onOpenCart,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  bool _isScrolled = false;
  bool _searchPinnedOpen = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    final nextScrolled = offset > 24;
    if (nextScrolled != _isScrolled) {
      setState(() {
        _isScrolled = nextScrolled;
        // Fold manual search toggle when user scrolls further while input is empty
        if (nextScrolled && _searchQuery.isEmpty && !_searchFocusNode.hasFocus) {
          _searchPinnedOpen = false;
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  bool get _showSearchBar => !_isScrolled || _searchPinnedOpen || _searchQuery.isNotEmpty;

  void _toggleSearch() {
    setState(() {
      if (_showSearchBar && (_isScrolled || _searchPinnedOpen)) {
        _searchController.clear();
        _searchQuery = '';
        _searchPinnedOpen = false;
        _searchFocusNode.unfocus();
      } else {
        _searchPinnedOpen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _searchFocusNode.requestFocus();
        });
      }
    });
  }

  Color _getCategoryTint(String category) {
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

  void _showNotificationSnackBar(BuildContext context, String message, {bool isError = false}) {
    TopToast.show(context, message: message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final inventoryService = context.watch<InventoryService>();
    final cartService = context.watch<CartService>();

    final products = inventoryService.filteredProducts.where((p) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.name.toLowerCase().contains(q) || p.sku.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Stack(
        children: [
          Column(
            children: [
              // Unified Pinned Header: Products + Search Button + Refresh Button + Category Chips
              Container(
                color: Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Products',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: _showSearchBar ? 'Hide Search' : 'Search Products',
                            icon: Icon(
                              _searchPinnedOpen && _isScrolled ? Icons.close : Icons.search,
                              color: _searchPinnedOpen || _searchQuery.isNotEmpty
                                  ? AppTheme.brandEmerald
                                  : const Color(0xFF475569),
                            ),
                            onPressed: _toggleSearch,
                          ),
                          IconButton(
                            tooltip: 'Refresh Catalog',
                            icon: const Icon(Icons.refresh, color: Color(0xFF475569)),
                            onPressed: () => inventoryService.loadProducts(),
                          ),
                        ],
                      ),
                    ),

                    // Collapsible Search Bar (folds away smoothly while scrolling down)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOut,
                      alignment: Alignment.topCenter,
                      child: _showSearchBar
                          ? Padding(
                              padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                              child: Container(
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppTheme.borderSubtle),
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  onChanged: (val) => setState(() => _searchQuery = val),
                                  style: const TextStyle(fontSize: 14, color: AppTheme.textMain),
                                  decoration: InputDecoration(
                                    hintText: 'Search buckets, drums, crates...',
                                    hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                                    prefixIcon: const Icon(Icons.search, size: 19, color: AppTheme.textMuted),
                                    suffixIcon: _searchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.cancel, size: 18, color: Color(0xFF94A3B8)),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() => _searchQuery = '');
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox(width: double.infinity, height: 0),
                    ),

                    // Category Filter Pills
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10, top: 2),
                      child: SizedBox(
                        height: 34,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: inventoryService.categories.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final cat = inventoryService.categories[idx];
                            final isSelected = inventoryService.selectedCategory == cat;
                            return GestureDetector(
                              onTap: () => inventoryService.setCategory(cat),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  gradient: isSelected ? AppTheme.brandGradient : null,
                                  color: isSelected ? null : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? AppTheme.brandEmerald : AppTheme.borderSubtle,
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : const Color(0xFF334155),
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppTheme.borderSubtle),
                  ],
                ),
              ),

              // Responsive Product Grid
              Expanded(
                child: inventoryService.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.brandEmerald),
                      )
                    : products.isEmpty
                        ? const Center(
                            child: Text(
                              'No products found matching your search.',
                              style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final crossAxisCount = width >= 680 ? 3 : 2;
                              final cardWidth =
                                  (width - 24 - (crossAxisCount - 1) * 12) / crossAxisCount;
                              final imageHeight = (cardWidth * 0.62).clamp(92.0, 128.0);
                              final textScale =
                                  MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
                              final detailsHeight = 104.0 * textScale;
                              final cardExtent = imageHeight + detailsHeight;

                              return GridView.builder(
                                controller: _scrollController,
                                padding: EdgeInsets.fromLTRB(
                                  12,
                                  12,
                                  12,
                                  cartService.totalPackages > 0 ? 86 : 20,
                                ),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: cardExtent,
                                ),
                                itemCount: products.length,
                                itemBuilder: (context, idx) {
                                  final product = products[idx];
                                  return _buildProductCard(
                                    context,
                                    product,
                                    cartService,
                                    imageHeight: imageHeight,
                                  );
                                },
                              );
                            },
                          ),
              ),
            ],
          ),

          // Floating Bottom Cart Bar
          if (cartService.totalPackages > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: _buildFloatingCartBar(context, cartService),
            ),
        ],
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Product product,
    CartService cartService, {
    required double imageHeight,
  }) {
    final qty = cartService.items[product.id]?.packages ?? 0;
    final catColor = _getCategoryTint(product.category);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Image Box (proportional height per device width)
          GestureDetector(
            onTap: () => _showProductDetailsModal(context, product, cartService),
            child: Container(
              height: imageHeight,
              width: double.infinity,
              decoration: BoxDecoration(
                color: catColor.withOpacity(0.35),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ProductImageBox(
                      imageUrl: product.imageUrl,
                      category: product.category,
                      iconSize: 44,
                      fit: BoxFit.cover,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                    ),
                  ),
                  if (product.isMadeToOrder)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: TagFactory.build(
                        AppTagType.madeToOrder,
                        customLabel: 'Backorder',
                        compact: true,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Tight Responsive Details (Zero Middle Void)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => _showProductDetailsModal(context, product, cartService),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${product.unitsPerPackage} pcs / pkg',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '₹${product.unitPrice.toStringAsFixed(0)}/pc',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                              ),
                            ),
                            Text(
                              '₹${product.packagePrice.toStringAsFixed(0)}/pkg',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      _buildAddButton(context, product, cartService, qty),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(
    BuildContext context,
    Product product,
    CartService cartService,
    int qty, {
    bool isLarge = false,
  }) {
    if (qty == 0) {
      return InkWell(
        onTap: () {
          cartService.addItem(product, 1);
          _showNotificationSnackBar(context, 'Added ${product.name} to cart');
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isLarge ? 24 : 12,
            vertical: isLarge ? 10 : 6,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.brandEmerald, width: 1.5),
          ),
          child: Text(
            'ADD',
            style: TextStyle(
              fontSize: isLarge ? 14 : 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.brandEmerald,
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isLarge ? 8 : 4,
        vertical: isLarge ? 4 : 2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => cartService.updatePackages(product.id, qty - 1),
            child: Padding(
              padding: EdgeInsets.all(isLarge ? 6 : 2),
              child: Icon(Icons.remove, size: isLarge ? 18 : 14, color: Colors.white),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isLarge ? 12 : 6),
            child: Text(
              '$qty',
              style: TextStyle(
                fontSize: isLarge ? 14 : 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          InkWell(
            onTap: () => cartService.updatePackages(product.id, qty + 1),
            child: Padding(
              padding: EdgeInsets.all(isLarge ? 6 : 2),
              child: Icon(Icons.add, size: isLarge ? 18 : 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showProductDetailsModal(
    BuildContext context,
    Product product,
    CartService cartService,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<CartService>(
          builder: (modalContext, liveCartService, child) {
            final currentQty = liveCartService.items[product.id]?.packages ?? 0;
            final catColor = _getCategoryTint(product.category);

            return Container(
              height: MediaQuery.of(context).size.height * 0.72,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          product.sku,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: AppTheme.textMuted),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 170,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: catColor.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ProductImageBox(
                              imageUrl: product.imageUrl,
                              category: product.category,
                              iconSize: 80,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  product.category,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TagFactory.build(
                                product.isMadeToOrder
                                    ? AppTagType.madeToOrder
                                    : AppTagType.readyStock,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            product.description ??
                                'Durable virgin polymer molded for heavy duty commercial and domestic utility.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                _buildSpecRow('Standard Packaging', '${product.unitsPerPackage} pieces per package'),
                                const Divider(height: 16, color: AppTheme.borderSubtle),
                                _buildSpecRow('Unit Price (Approx)', CurrencyFormatter.formatApprox(product.unitPrice)),
                                const Divider(height: 16, color: AppTheme.borderSubtle),
                                _buildSpecRow('Package Price', CurrencyFormatter.formatApprox(product.packagePrice)),
                                const Divider(height: 16, color: AppTheme.borderSubtle),
                                _buildSpecRow('Batch Lead Time', '${product.productionLeadDaysPerBatch} working days'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Package Price',
                              style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                            ),
                            Text(
                              CurrencyFormatter.formatApprox(product.packagePrice),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textMain,
                              ),
                            ),
                          ],
                        ),
                        _buildAddButton(
                          context,
                          product,
                          liveCartService,
                          currentQty,
                          isLarge: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMain),
        ),
      ],
    );
  }

  Widget _buildFloatingCartBar(BuildContext context, CartService cartService) {
    return GestureDetector(
      onTap: () {
        if (widget.onOpenCart != null) {
          widget.onOpenCart!();
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CartScreen()),
          );
        }
      },
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          gradient: AppTheme.brandGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brandEmerald.withOpacity(0.32),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cartService.totalPackages} ${cartService.totalPackages == 1 ? 'Package' : 'Packages'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatApprox(cartService.grandTotalApprox),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Row(
              children: [
                Text(
                  'View Cart',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward_ios, color: Colors.white, size: 13),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
