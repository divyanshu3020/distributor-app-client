import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../models/app_notification.dart';

class NotificationService extends ChangeNotifier {
  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _activeUserId;

  List<AppNotification> get notifications {
    if (_activeUserId == null) return _notifications;
    return _notifications.where((n) => n.userId == _activeUserId || n.userId == 'all').toList();
  }

  bool get isLoading => _isLoading;
  int get unreadCount => notifications.where((n) => !n.isRead).length;

  NotificationService() {
    _notifications = _getFallbackNotifications('00000000-0000-0000-0000-000000000003');
  }

  void setActiveUser(String? userId) {
    if (_activeUserId != userId) {
      _activeUserId = userId;
      notifyListeners();
    }
  }

  Future<void> loadNotifications([String? userId]) async {
    if (userId != null) _activeUserId = userId;
    _isLoading = true;
    notifyListeners();

    try {
      final sb = SupabaseService.instance;
      if (sb.isInitialized && sb.isAuthenticated && userId != null) {
        final data = await sb.notifications
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false);
        _notifications = (data as List).map((i) => AppNotification.fromJson(i)).toList();
      } else if (_notifications.isEmpty) {
        _notifications = _getFallbackNotifications(userId ?? '00000000-0000-0000-0000-000000000003');
      }
    } catch (e) {
      debugPrint('Notification load note: $e');
      if (_notifications.isEmpty) {
        _notifications = _getFallbackNotifications(userId ?? '00000000-0000-0000-0000-000000000003');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Adds a targeted notification strictly for [userId] (never leaks to other distributors)
  void addTargetedNotification({
    required String userId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? metadata,
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        title: title,
        body: body,
        type: type,
        metadata: metadata,
        isRead: false,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void markAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _notifications[idx] = AppNotification(
        id: _notifications[idx].id,
        userId: _notifications[idx].userId,
        title: _notifications[idx].title,
        body: _notifications[idx].body,
        type: _notifications[idx].type,
        metadata: _notifications[idx].metadata,
        isRead: true,
        createdAt: _notifications[idx].createdAt,
      );
      notifyListeners();
    }
  }

  void markAllAsRead() {
    _notifications = _notifications.map((n) {
      if (_activeUserId != null && n.userId != _activeUserId && n.userId != 'all') return n;
      return AppNotification(
        id: n.id,
        userId: n.userId,
        title: n.title,
        body: n.body,
        type: n.type,
        metadata: n.metadata,
        isRead: true,
        createdAt: n.createdAt,
      );
    }).toList();
    notifyListeners();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void clearAll() {
    if (_activeUserId == null) {
      _notifications.clear();
    } else {
      _notifications.removeWhere((n) => n.userId == _activeUserId || n.userId == 'all');
    }
    notifyListeners();
  }

  // Zomato/Swiggy-style catchy reorder reminder simulator
  void simulateZomatoNudge() {
    final nudges = [
      {
        'title': '⚡ Stock Running Thin?',
        'body': 'Distributors in your area just booked 400+ packages of 20L Heavy Buckets. Reorder now to skip the production wait!',
        'type': 'reorder_reminder',
      },
      {
        'title': '📦 Don\'t Let Your Warehouse Run Dry!',
        'body': 'Construction season is peaking! Book your batch of 18" and 22" Heavy Tubs before machine slots fill up.',
        'type': 'reorder_reminder',
      },
      {
        'title': '🔥 Top Seller Alert: Deluxe Stools',
        'body': 'Household stools are moving fast. Book your next batch today!',
        'type': 'reorder_reminder',
      },
      {
        'title': '🚚 Freight Priority Available',
        'body': 'Book your bulk crate order today and get priority Truck allocation for guaranteed dispatch.',
        'type': 'reorder_reminder',
      },
    ];

    final pick = nudges[DateTime.now().millisecond % nudges.length];

    addTargetedNotification(
      userId: _activeUserId ?? '00000000-0000-0000-0000-000000000003',
      title: pick['title']!,
      body: pick['body']!,
      type: pick['type']!,
    );
  }

  List<AppNotification> _getFallbackNotifications(String targetUserId) {
    return [
      AppNotification(
        id: 'notif-1',
        userId: targetUserId,
        title: '🚚 Order Dispatched (#PO-202612-003)',
        body: 'Order #PO-202612-003 is on the way! Vehicle: MH 04 AB 8844 • Driver: Ramesh Kumar (+91 98765 12345).',
        type: 'dispatch_alert',
        metadata: const {'orderNumber': 'PO-202612-003', 'stage': 'dispatched'},
        isRead: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      AppNotification(
        id: 'notif-2',
        userId: targetUserId,
        title: '⚡ Stock Running Thin?',
        body: 'Distributors in your area just booked 400+ packages of 20L Heavy Buckets. Reorder now to skip the production queue!',
        type: 'reorder_reminder',
        isRead: false,
        createdAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
    ];
  }
}
