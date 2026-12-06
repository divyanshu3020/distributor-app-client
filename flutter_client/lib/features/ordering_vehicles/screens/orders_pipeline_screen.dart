import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../../notifications/services/notification_service.dart';
import '../models/app_order.dart';
import '../services/order_service.dart';
import 'order_detail_screen.dart';

enum _OrderSortBy { date, value, dispatchDate }

class OrdersPipelineScreen extends StatefulWidget {
  final bool showAppBar;

  const OrdersPipelineScreen({
    super.key,
    this.showAppBar = false,
  });

  @override
  State<OrdersPipelineScreen> createState() => _OrdersPipelineScreenState();
}

class _OrdersPipelineScreenState extends State<OrdersPipelineScreen> {
  String _statusFilter = 'all';
  _OrderSortBy _sortBy = _OrderSortBy.date;
  bool _sortAscending = false; // Latest first by default

  static const _stageSequence = [
    ('confirmed', 'Confirmed'),
    ('in_production', 'Production'),
    ('packing', 'Packaging'),
    ('loading', 'Loading'),
  ];

  List<AppOrder> _applyFilterAndSort(List<AppOrder> input) {
    var list = input.where((order) {
      if (_statusFilter == 'all') return true;
      return order.status.toLowerCase() == _statusFilter;
    }).toList();

    list.sort((a, b) {
      int cmp;
      switch (_sortBy) {
        case _OrderSortBy.value:
          cmp = a.grandTotal.compareTo(b.grandTotal);
          break;
        case _OrderSortBy.dispatchDate:
          cmp = a.estimatedDispatchDate.compareTo(b.estimatedDispatchDate);
          break;
        case _OrderSortBy.date:
          cmp = a.createdAt.compareTo(b.createdAt);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });

    return list;
  }

  String _sortLabel() {
    switch (_sortBy) {
      case _OrderSortBy.date:
        return _sortAscending ? 'Oldest First' : 'Latest First';
      case _OrderSortBy.value:
        return _sortAscending ? 'Low Value' : 'High Value';
      case _OrderSortBy.dispatchDate:
        return _sortAscending ? 'Earliest Dispatch' : 'Latest Dispatch';
    }
  }

  void _openFilterSortSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sort & Filter B2B Orders',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                  ),
                  const SizedBox(height: 14),
                  const Text('Sort Field', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Order Date'),
                        selected: _sortBy == _OrderSortBy.date,
                        onSelected: (_) {
                          setState(() => _sortBy = _OrderSortBy.date);
                          setModalState(() {});
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Order Value'),
                        selected: _sortBy == _OrderSortBy.value,
                        onSelected: (_) {
                          setState(() => _sortBy = _OrderSortBy.value);
                          setModalState(() {});
                        },
                      ),
                      ChoiceChip(
                        label: const Text('Tentative Dispatch'),
                        selected: _sortBy == _OrderSortBy.dispatchDate,
                        onSelected: (_) {
                          setState(() => _sortBy = _OrderSortBy.dispatchDate);
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Direction', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Descending'), icon: Icon(Icons.arrow_downward, size: 14)),
                          ButtonSegment(value: true, label: Text('Ascending'), icon: Icon(Icons.arrow_upward, size: 14)),
                        ],
                        selected: {_sortAscending},
                        onSelectionChanged: (sel) {
                          setState(() => _sortAscending = sel.first);
                          setModalState(() {});
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Filter by Stage', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textMuted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _filterChip('all', 'All Active', setModalState),
                      _filterChip('confirmed', 'Confirmed', setModalState),
                      _filterChip('in_production', 'Production', setModalState),
                      _filterChip('packing', 'Packaging', setModalState),
                      _filterChip('loading', 'Loading', setModalState),
                      _filterChip('dispatched', 'Dispatched', setModalState),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Apply'),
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

  Widget _filterChip(String value, String label, StateSetter setModalState) {
    return ChoiceChip(
      label: Text(label),
      selected: _statusFilter == value,
      onSelected: (_) {
        setState(() => _statusFilter = value);
        setModalState(() {});
      },
    );
  }

  void _openStatusSelector(AppOrder order) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Update Status • #${order.orderNumber}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textMain),
            ),
            const SizedBox(height: 4),
            Text(
              order.distributorName,
              style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 14),
            ..._stageSequence.map((stage) {
              final isCurrent = order.status.toLowerCase() == stage.$1;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(
                  isCurrent ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: isCurrent ? AppTheme.primaryBlue : AppTheme.textMuted,
                ),
                title: Text(
                  stage.$2,
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    color: AppTheme.textMain,
                  ),
                ),
                trailing: isCurrent ? StatusBadge(status: stage.$1) : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  final orderService = context.read<OrderService>();
                  final notifService = context.read<NotificationService>();
                  final ok = await orderService.advanceStatus(
                    orderId: order.id,
                    newStatus: stage.$1,
                    notificationService: notifService,
                  );
                  if (!mounted) return;
                  if (ok) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Order #${order.orderNumber} updated to ${stage.$2}.'),
                        backgroundColor: AppTheme.successGreen,
                      ),
                    );
                  } else if (orderService.error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(orderService.error!), backgroundColor: AppTheme.alertRed),
                    );
                  }
                },
              );
            }),
            const Divider(),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.local_shipping_outlined, color: AppTheme.primaryBlue),
              title: const Text('Ready to Dispatch? Enter Vehicle & Driver Details', style: TextStyle(fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(ctx);
                _showDispatchDialog(order);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDispatchDialog(AppOrder order) {
    final driverNameCtrl = TextEditingController(text: order.driverName ?? '');
    final driverPhoneCtrl = TextEditingController(text: order.driverPhone ?? '');
    final vehicleNumCtrl = TextEditingController(text: order.vehicleNumber ?? '');
    final notesCtrl = TextEditingController(text: order.dispatchNotes ?? '');
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dispatch Details • #${order.orderNumber}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.primaryDark),
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.distributorName} • Notifies distributor automatically on submit.',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: driverNameCtrl,
                  label: 'Driver Full Name *',
                  hint: 'e.g. Ramesh Yadav',
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: driverPhoneCtrl,
                  label: 'Driver Phone Number (For Arrival OTP) *',
                  hint: '+91 98765 12345',
                  keyboardType: TextInputType.phone,
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: vehicleNumCtrl,
                  label: 'Vehicle License Plate *',
                  hint: 'MH 04 GD 4521',
                  prefixIcon: const Icon(Icons.local_shipping_outlined),
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: notesCtrl,
                  label: 'Dispatch Notes (Optional)',
                  hint: 'Loaded at Bay 2 / Gate Instructions',
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
                const SizedBox(height: 20),
                CustomButton(
                  text: 'Confirm Dispatch & Notify Distributor',
                  icon: Icons.send_outlined,
                  isLoading: submitting,
                  onPressed: () async {
                    if (driverNameCtrl.text.trim().isEmpty ||
                        driverPhoneCtrl.text.trim().isEmpty ||
                        vehicleNumCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter Driver Name, Phone, and Vehicle Number.'),
                          backgroundColor: AppTheme.alertRed,
                        ),
                      );
                      return;
                    }
                    setModalState(() => submitting = true);
                    final orderService = context.read<OrderService>();
                    final notifService = context.read<NotificationService>();

                    final success = await orderService.dispatchOrder(
                      orderId: order.id,
                      driverName: driverNameCtrl.text.trim(),
                      driverPhone: driverPhoneCtrl.text.trim(),
                      vehicleNumber: vehicleNumCtrl.text.trim().toUpperCase(),
                      expectedArrival: DateTime.now().add(const Duration(hours: 6)),
                      dispatchNotes: notesCtrl.text.trim(),
                      notificationService: notifService,
                    );

                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (!mounted) return;

                    if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Order #${order.orderNumber} dispatched! ${order.distributorName} notified.'),
                          backgroundColor: AppTheme.successGreen,
                        ),
                      );
                    } else if (orderService.error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(orderService.error!), backgroundColor: AppTheme.alertRed),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteOrder(AppOrder order, bool isSuperAdmin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Order?'),
        content: Text('Permanently delete Order #${order.orderNumber} for ${order.distributorName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.alertRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    final orderService = context.read<OrderService>();
    final ok = await orderService.deleteOrder(orderId: order.id, isSuperAdmin: isSuperAdmin);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.orderNumber} deleted.')),
      );
    } else if (orderService.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(orderService.error!), backgroundColor: AppTheme.alertRed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderService = context.watch<OrderService>();
    final authService = context.watch<AuthService>();
    final profile = authService.currentProfile;
    final isSuperAdmin = profile?.role == 'super_admin';

    final filteredOrders = _applyFilterAndSort(orderService.pipelineOrders);

    final bodyContent = Column(
      children: [
        // Top Filter & Sort Bar
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active B2B Orders (${filteredOrders.length})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textMain),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sorted: ${_sortLabel()} • Stage: ${_statusFilter == 'all' ? 'All Active' : _statusFilter}',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _sortAscending ? 'Switch to Descending' : 'Switch to Ascending',
                icon: Icon(
                  _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 20,
                  color: AppTheme.primaryBlue,
                ),
                onPressed: () => setState(() => _sortAscending = !_sortAscending),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Filter', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  minimumSize: Size.zero,
                ),
                onPressed: _openFilterSortSheet,
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppTheme.borderSubtle),

        // Orders List
        Expanded(
          child: orderService.isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredOrders.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 10),
                            const Text(
                              'No orders match this filter.',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textMain),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredOrders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];
                        return _buildOrderPipelineCard(order, isSuperAdmin);
                      },
                    ),
        ),
      ],
    );

    if (widget.showAppBar) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundLight,
        appBar: AppBar(title: const Text('B2B Order Pipeline')),
        body: bodyContent,
      );
    }

    return Container(
      color: AppTheme.backgroundLight,
      child: bodyContent,
    );
  }

  Widget _buildOrderPipelineCard(AppOrder order, bool isSuperAdmin) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailScreen(orderId: order.id, initialOrder: order),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.distributorName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '#${order.orderNumber} • ${order.totalPackages} pkg • ${CurrencyFormatter.format(order.grandTotal)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.event_available_outlined, size: 13, color: AppTheme.primaryBlue),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Est. Dispatch: ${DateFormatter.formatDate(order.estimatedDispatchDate)}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.primaryBlue),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (isSuperAdmin)
                IconButton(
                  tooltip: 'Delete Order',
                  icon: const Icon(Icons.delete_outline, color: AppTheme.alertRed, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => _confirmDeleteOrder(order, isSuperAdmin),
                ),
            ],
          ),
          const Divider(height: 20, color: AppTheme.borderSubtle),
          // Status button & Dispatch button side-by-side on the right
          Row(
            children: [
              Text(
                DateFormatter.formatDateTime(order.createdAt),
                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
              ),
              const Spacer(),
              InkWell(
                onTap: () => _openStatusSelector(order),
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StatusBadge(status: order.status),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down, size: 18, color: AppTheme.textMuted),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.local_shipping_outlined, size: 15),
                label: Text(
                  order.isDispatchedOrOut ? 'Edit Dispatch' : 'Dispatch',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: order.isDispatchedOrOut ? const Color(0xFF0369A1) : const Color(0xFF0C831F),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  minimumSize: Size.zero,
                ),
                onPressed: () => _showDispatchDialog(order),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
