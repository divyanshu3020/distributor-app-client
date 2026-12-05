import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../services/analytics_service.dart';
import 'distributor_detail_screen.dart';

enum DistributorSortField {
  frequency,
  revenue,
  avgOrderValue,
  packages,
  recentOrder,
}

enum DistributorFilterKey {
  highFrequency,
  highOrderValue,
  consistent,
  bulkVolume,
  inactive,
}

class DistributorsDirectoryScreen extends StatefulWidget {
  final List<DistributorAnalytics> distributors;

  const DistributorsDirectoryScreen({
    super.key,
    required this.distributors,
  });

  @override
  State<DistributorsDirectoryScreen> createState() => _DistributorsDirectoryScreenState();
}

class _DistributorsDirectoryScreenState extends State<DistributorsDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DistributorSortField _sortField = DistributorSortField.frequency;
  bool _isDescending = true;
  final Set<DistributorFilterKey> _activeFilters = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _filterLabel(DistributorFilterKey key) {
    switch (key) {
      case DistributorFilterKey.highFrequency:
        return 'High Order Frequency';
      case DistributorFilterKey.highOrderValue:
        return 'High Order Value';
      case DistributorFilterKey.consistent:
        return 'Consistent Distributor';
      case DistributorFilterKey.bulkVolume:
        return 'Bulk Volume (500+ Pkgs)';
      case DistributorFilterKey.inactive:
        return 'Inactive (10+ Days)';
    }
  }

  String _sortLabel(DistributorSortField field) {
    switch (field) {
      case DistributorSortField.frequency:
        return 'Order Frequency';
      case DistributorSortField.revenue:
        return 'Total Spend';
      case DistributorSortField.avgOrderValue:
        return 'Avg Order Value';
      case DistributorSortField.packages:
        return 'Total Packages';
      case DistributorSortField.recentOrder:
        return 'Recent Activity';
    }
  }

  bool _matchesFilters(DistributorAnalytics d) {
    if (_activeFilters.isEmpty) return true;
    for (final f in _activeFilters) {
      switch (f) {
        case DistributorFilterKey.highFrequency:
          if (!d.isHighFrequency) return false;
          break;
        case DistributorFilterKey.highOrderValue:
          if (!d.isHighOrderValue) return false;
          break;
        case DistributorFilterKey.consistent:
          if (!d.isConsistentBuyer) return false;
          break;
        case DistributorFilterKey.bulkVolume:
          if (!d.isBulkVolume) return false;
          break;
        case DistributorFilterKey.inactive:
          if (!d.isInactive) return false;
          break;
      }
    }
    return true;
  }

  List<DistributorAnalytics> get _visibleDistributors {
    final filtered = widget.distributors.where((d) {
      if (!_matchesFilters(d)) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return d.businessName.toLowerCase().contains(q) ||
          d.contactName.toLowerCase().contains(q) ||
          d.phone.toLowerCase().contains(q) ||
          d.address.toLowerCase().contains(q) ||
          (d.gstNumber?.toLowerCase().contains(q) ?? false);
    }).toList();

    filtered.sort((a, b) {
      int cmp;
      switch (_sortField) {
        case DistributorSortField.frequency:
          cmp = a.totalOrders.compareTo(b.totalOrders);
          if (cmp == 0) cmp = a.totalSpent.compareTo(b.totalSpent);
          break;
        case DistributorSortField.revenue:
          cmp = a.totalSpent.compareTo(b.totalSpent);
          if (cmp == 0) cmp = a.totalOrders.compareTo(b.totalOrders);
          break;
        case DistributorSortField.avgOrderValue:
          cmp = a.averageOrderValue.compareTo(b.averageOrderValue);
          break;
        case DistributorSortField.packages:
          cmp = a.totalPackages.compareTo(b.totalPackages);
          break;
        case DistributorSortField.recentOrder:
          cmp = a.lastOrderDate.compareTo(b.lastOrderDate);
          break;
      }
      return _isDescending ? -cmp : cmp;
    });

    return filtered;
  }

  void _openFilterSheet() {
    final tempFilters = Set<DistributorFilterKey>.from(_activeFilters);
    var tempSort = _sortField;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter & Sort Distributors',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            tempFilters.clear();
                            tempSort = DistributorSortField.frequency;
                          });
                        },
                        child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const Divider(color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 8),

                  // Multi-select Segment Filters
                  const Text(
                    'Distributor Segments (Select Multiple)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DistributorFilterKey.values.map((key) {
                      final selected = tempFilters.contains(key);
                      return FilterChip(
                        label: Text(_filterLabel(key)),
                        selected: selected,
                        selectedColor: const Color(0xFFF0FDF4),
                        checkmarkColor: const Color(0xFF0C831F),
                        backgroundColor: const Color(0xFFF8FAFC),
                        side: BorderSide(
                          color: selected ? const Color(0xFF0C831F) : const Color(0xFFE2E8F0),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? const Color(0xFF166534) : AppTheme.textMain,
                        ),
                        onSelected: (isChecked) {
                          setModalState(() {
                            if (isChecked) {
                              tempFilters.add(key);
                            } else {
                              tempFilters.remove(key);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),

                  // Sort Metric Selector
                  const Text(
                    'Sort Distributors By',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DistributorSortField.values.map((field) {
                      final selected = tempSort == field;
                      return ChoiceChip(
                        label: Text(_sortLabel(field)),
                        selected: selected,
                        selectedColor: const Color(0xFF0F2942),
                        backgroundColor: const Color(0xFFF8FAFC),
                        side: BorderSide(
                          color: selected ? const Color(0xFF0F2942) : const Color(0xFFE2E8F0),
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? Colors.white : AppTheme.textMain,
                        ),
                        onSelected: (_) => setModalState(() => tempSort = field),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),

                  // Apply Button
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0C831F),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        setState(() {
                          _activeFilters
                            ..clear()
                            ..addAll(tempFilters);
                          _sortField = tempSort;
                        });
                        Navigator.of(ctx).pop();
                      },
                      child: const Text(
                        'Apply Filters',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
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

  @override
  Widget build(BuildContext context) {
    final items = _visibleDistributors;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Distributors Directory',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            Text(
              '${items.length} of ${widget.distributors.length} Partners • Sorted by ${_sortLabel(_sortField)}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Clean White Search + Filter + Asc/Desc Control Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar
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
                      hintText: 'Search business, contact, phone, city or GST...',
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

                // Filter Button + Asc/Desc Order Toggle Button
                Row(
                  children: [
                    // Filter Button with Active Count Badge
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _openFilterSheet,
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: Text(
                          _activeFilters.isEmpty
                              ? 'Filters (${_sortLabel(_sortField)})'
                              : 'Filters • ${_activeFilters.length} active',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _activeFilters.isNotEmpty
                              ? const Color(0xFF0C831F)
                              : AppTheme.primaryDark,
                          backgroundColor: _activeFilters.isNotEmpty
                              ? const Color(0xFFF0FDF4)
                              : Colors.white,
                          side: BorderSide(
                            color: _activeFilters.isNotEmpty
                                ? const Color(0xFF0C831F)
                                : const Color(0xFFCBD5E1),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Ascending / Descending Order Toggle Button
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _isDescending = !_isDescending),
                      icon: Icon(
                        _isDescending ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                        size: 16,
                      ),
                      label: Text(
                        _isDescending ? 'High → Low' : 'Low → High',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F2942),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),

                // Active Filter Pills Strip (Removable)
                if (_activeFilters.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 30,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: _activeFilters.map((f) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InputChip(
                            label: Text(
                              _filterLabel(f),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF166534),
                              ),
                            ),
                            backgroundColor: const Color(0xFFF0FDF4),
                            deleteIconColor: const Color(0xFF166534),
                            side: const BorderSide(color: Color(0xFF86EFAC)),
                            visualDensity: VisualDensity.compact,
                            onDeleted: () => setState(() => _activeFilters.remove(f)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Sleek Mobile Card-Rows (Clean Line-by-Line Feel with Subtle High-Frequency Cue)
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.filter_alt_off_outlined, size: 48, color: Color(0xFFCBD5E1)),
                        const SizedBox(height: 10),
                        const Text(
                          'No distributors match these filters.',
                          style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                        ),
                        if (_activeFilters.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() => _activeFilters.clear()),
                            child: const Text('Clear All Filters'),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final d = items[idx];
                      final isHighFreq = d.isHighFrequency;

                      return GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => DistributorDetailScreen(distributor: d),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isHighFreq ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.025),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Subtle Left Cue Bar for High-Frequency Buyers (without coloring entire card)
                                if (isHighFreq)
                                  Container(
                                    width: 4,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF0C831F),
                                      borderRadius: BorderRadius.horizontal(left: Radius.circular(13)),
                                    ),
                                  ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Line 1: Business Name + Subtle High-Freq Dot/Tag + Chevron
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
                                            if (isHighFreq) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFF0FDF4),
                                                  borderRadius: BorderRadius.circular(5),
                                                ),
                                                child: const Text(
                                                  'High Freq',
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF166534),
                                                  ),
                                                ),
                                              ),
                                            ],
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              size: 18,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),

                                        // Line 2: Contact • Phone • Last Order
                                        Text(
                                          '${d.contactName} • Last: ${DateFormatter.formatDate(d.lastOrderDate)}',
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 10),
                                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                                        const SizedBox(height: 8),

                                        // Line 3: Sleek Single-Skim Metrics Strip
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildCompactMetric(
                                                'Frequency',
                                                '${d.totalOrders} orders',
                                                isHighFreq ? const Color(0xFF0C831F) : AppTheme.primaryBlue,
                                              ),
                                            ),
                                            Container(width: 1, height: 22, color: const Color(0xFFE2E8F0)),
                                            Expanded(
                                              child: _buildCompactMetric(
                                                'Total Spend',
                                                CurrencyFormatter.format(d.totalSpent, showDecimals: false),
                                                AppTheme.primaryDark,
                                                alignCenter: true,
                                              ),
                                            ),
                                            Container(width: 1, height: 22, color: const Color(0xFFE2E8F0)),
                                            Expanded(
                                              child: _buildCompactMetric(
                                                'Avg Order',
                                                CurrencyFormatter.format(d.averageOrderValue, showDecimals: false),
                                                const Color(0xFF475569),
                                                alignEnd: true,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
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

  Widget _buildCompactMetric(
    String label,
    String value,
    Color valueColor, {
    bool alignCenter = false,
    bool alignEnd = false,
  }) {
    final align = alignEnd
        ? CrossAxisAlignment.end
        : alignCenter
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start;

    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: valueColor),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
