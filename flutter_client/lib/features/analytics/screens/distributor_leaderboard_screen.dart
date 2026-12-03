import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/status_badge.dart';
import '../services/analytics_service.dart';

class DistributorLeaderboardScreen extends StatefulWidget {
  final List<DistributorAnalytics> distributors;

  const DistributorLeaderboardScreen({
    super.key,
    required this.distributors,
  });

  @override
  State<DistributorLeaderboardScreen> createState() => _DistributorLeaderboardScreenState();
}

class _DistributorLeaderboardScreenState extends State<DistributorLeaderboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortMode = 'revenue'; // 'revenue', 'frequency', 'packages', 'gold_fish'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DistributorAnalytics> get _filteredList {
    final list = widget.distributors.where((d) {
      if (_sortMode == 'gold_fish' && !d.isGoldFish) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return d.businessName.toLowerCase().contains(q) ||
          d.contactName.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q) ||
          (d.gstNumber?.toLowerCase().contains(q) ?? false);
    }).toList();

    switch (_sortMode) {
      case 'frequency':
        list.sort((a, b) {
          final cmp = b.totalOrders.compareTo(a.totalOrders);
          return cmp != 0 ? cmp : b.totalSpent.compareTo(a.totalSpent);
        });
        break;
      case 'packages':
        list.sort((a, b) => b.totalPackages.compareTo(a.totalPackages));
        break;
      case 'revenue':
      case 'gold_fish':
      default:
        list.sort((a, b) {
          final cmp = b.totalSpent.compareTo(a.totalSpent);
          return cmp != 0 ? cmp : b.totalOrders.compareTo(a.totalOrders);
        });
        break;
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredList;
    final goldFishCount = widget.distributors.where((d) => d.isGoldFish).length;
    final totalSpendAll = widget.distributors.fold<double>(0.0, (sum, d) => sum + d.totalSpent);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Distributors & Gold Fish Buyers',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${widget.distributors.length} Active Partners • $goldFishCount Gold Fish VIPs',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top Summary Banner + Search + Sort Pills
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                // Quick KPI Strip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium, color: Color(0xFFD97706), size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$goldFishCount Gold Fish Distributors Identified',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF92400E),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'High-frequency buyers (6+ orders or ₹3L+ spend) out of ${CurrencyFormatter.format(totalSpendAll, showDecimals: false)} total.',
                              style: const TextStyle(fontSize: 10, color: Color(0xFFB45309)),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Search Box
                Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search distributor, city, contact or GST...',
                      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                      prefixIcon: const Icon(Icons.search, size: 19, color: Color(0xFF64748B)),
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
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Sort / Filter Pills
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _buildFilterChip('revenue', 'Highest Revenue'),
                      const SizedBox(width: 8),
                      _buildFilterChip('frequency', 'Order Frequency'),
                      const SizedBox(width: 8),
                      _buildFilterChip('packages', 'Total Packages'),
                      const SizedBox(width: 8),
                      _buildFilterChip('gold_fish', 'Gold Fish Only'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Distributor Cards List
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text(
                      'No matching distributors found.',
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, idx) {
                      final d = items[idx];
                      final isTopGold = d.isGoldFish;

                      return GestureDetector(
                        onTap: () => _showDistributorDetailSheet(context, d, idx + 1),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isTopGold ? const Color(0xFFFCD34D) : const Color(0xFFE2E8F0),
                              width: isTopGold ? 1.5 : 1.0,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isTopGold
                                    ? const Color(0xFFF59E0B).withOpacity(0.08)
                                    : Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header: Rank + Business Name + Tier Badge
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: isTopGold ? const Color(0xFFFEF3C7) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isTopGold ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '#${idx + 1}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: isTopGold ? const Color(0xFFB45309) : AppTheme.primaryDark,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                d.businessName,
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.textMain,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: isTopGold
                                                    ? const Color(0xFFFEF3C7)
                                                    : d.buyerTier == 'High Frequency'
                                                        ? const Color(0xFFDCFCE7)
                                                        : const Color(0xFFF1F5F9),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(
                                                  color: isTopGold
                                                      ? const Color(0xFFF59E0B)
                                                      : d.buyerTier == 'High Frequency'
                                                          ? const Color(0xFF86EFAC)
                                                          : const Color(0xFFCBD5E1),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (isTopGold) ...[
                                                    const Icon(Icons.star_rounded, size: 12, color: Color(0xFFD97706)),
                                                    const SizedBox(width: 3),
                                                  ],
                                                  Text(
                                                    d.buyerTier.toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w800,
                                                      color: isTopGold
                                                          ? const Color(0xFF92400E)
                                                          : d.buyerTier == 'High Frequency'
                                                              ? const Color(0xFF166534)
                                                              : const Color(0xFF475569),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${d.contactName} • Last order: ${DateFormatter.formatDate(d.lastOrderDate)}',
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // 3 Metrics Row
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatTile(
                                      'Total Spent',
                                      CurrencyFormatter.format(d.totalSpent, showDecimals: false),
                                      const Color(0xFF0C831F),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Frequency',
                                      '${d.totalOrders} orders',
                                      AppTheme.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildStatTile(
                                      'Packages',
                                      '${d.totalPackages} pkgs',
                                      AppTheme.primaryDark,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // Top Products + Tap Cue
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Top: ${d.topProducts.join(", ")}',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Orders →',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primaryBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String mode, String label) {
    final selected = _sortMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _sortMode = mode),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F2942) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? const Color(0xFF0F2942) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _showDistributorDetailSheet(BuildContext context, DistributorAnalytics d, int rank) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.84,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Rank #$rank • ${d.buyerTier}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: d.isGoldFish ? const Color(0xFFD97706) : AppTheme.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            d.businessName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryDark,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),

              // Scrollable Details
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Contact & GST Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            _buildDetailRow(Icons.person_outline, 'Contact Person', d.contactName),
                            _buildDetailRow(Icons.phone_outlined, 'Phone', d.phone),
                            if (d.gstNumber != null && d.gstNumber!.isNotEmpty)
                              _buildDetailRow(Icons.assignment_ind_outlined, 'GSTIN', d.gstNumber!),
                            _buildDetailRow(Icons.location_on_outlined, 'Address', d.address, isLast: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Lifetime Performance Grid
                      const Text(
                        'Buying Behavior & Frequency',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.primaryDark),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatTile(
                              'Lifetime Spend',
                              CurrencyFormatter.format(d.totalSpent, showDecimals: false),
                              const Color(0xFF0C831F),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatTile(
                              'Avg Order Value',
                              CurrencyFormatter.format(d.averageOrderValue, showDecimals: false),
                              AppTheme.primaryBlue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatTile(
                              'Total Orders',
                              '${d.totalOrders} orders',
                              AppTheme.primaryDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatTile(
                              'Total Volume',
                              '${d.totalPackages} pkgs (${d.totalUnits} pcs)',
                              const Color(0xFFD97706),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Most Ordered Items
                      const Text(
                        'Most Ordered Products',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.primaryDark),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: d.topProducts.map((prod) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              prod,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0369A1),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),

                      // Recent Orders List
                      Text(
                        'Order History (${d.recentOrders.length})',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.primaryDark),
                      ),
                      const SizedBox(height: 10),
                      if (d.recentOrders.isEmpty)
                        const Text(
                          'No recorded orders yet for this distributor.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: d.recentOrders.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, oIdx) {
                            final o = d.recentOrders[oIdx];
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          o.orderNumber,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primaryDark,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      StatusBadge(status: o.status),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${DateFormatter.formatDate(o.orderDate)} • ${o.vehicleTier}',
                                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${o.totalPackages} pkgs (${o.totalUnits} pcs)',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        CurrencyFormatter.format(o.grandTotal, showDecimals: false),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF0C831F),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF64748B)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                Text(
                  value,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMain),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
