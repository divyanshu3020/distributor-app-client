# 19. Notification Service (`NotificationService`)

* **⬅️ Previous:** [18. Announcement Service](./18_announcement_service.md)
* **➡️ Next:** [20. Edge Fn: Push Notifications](./20_push_notifications_fn.md)
* **📁 Source Files:** `flutter_client/lib/features/notifications/services/notification_service.dart`, `app_notification.dart`

---

### 🎯 Why It Exists
* Manages per-user alerts (`NotificationCenterScreen` & TopBar unread badge): dispatch notices, production stage updates, and Zomato-style reorder nudges preventing last-minute ordering.

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`notifications`), `AppNotification`

### ⚙️ Parameters, Getters & Methods
* `notifications` (`List<AppNotification>`), `isLoading` (`bool`), `unreadCount` (`int`).
* `loadNotifications([String? userId])`: Queries `notifications` filtered by `user_id` ordered newest first; falls back to 3 demo alerts.
* `markAsRead(String id)` / `markAllAsRead()`: Marks items read in client state.
* `removeNotification(String id)` / `clearAll()`: Swipe-to-dismiss / Clear All in client state.
* `simulateZomatoNudge()`: Inserts a local catchy reorder reminder alert for demo testing.

### 👥 Roles Allowed
* **All Logged-In Users:** Each user reads/updates only their own `user_id` notifications (`notifications_select_policy` / `notifications_update_policy`).

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + user JWT.

### 🛡️ Security Score: **7 / 10**
* **Measures:** Strict per-user RLS (`user_id = auth.uid()`) prevents reading other distributors' order/dispatch alerts.
* **Possible Outer Attacks:**
  * Client actions `markAsRead`, `markAllAsRead`, `removeNotification`, and `clearAll` only mutate local memory (they don't persist `is_read = true` back to Supabase DB), so refreshing reloads unread items from DB.
  * `notifications_insert_policy` permits `user_id = auth.uid()`, allowing an authenticated user to craft fake self-notifications via direct API calls.

---

➡️ **Next in Chain:** [20. Edge Fn: Push Notifications](./20_push_notifications_fn.md)
