# 21. Analytics Service (`AnalyticsService`)

* **⬅️ Previous:** [20. Edge Fn: Push Notifications](./20_push_notifications_fn.md)
* **➡️ Next:** [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md)
* **📁 Source Files:** `flutter_client/lib/features/analytics/services/analytics_service.dart`, `admin_analytics_screen.dart`, `distributors_directory_screen.dart`, `distributor_detail_screen.dart`

---

### 🎯 Why It Exists
* Aggregates factory & partner KPIs for Super Admin: Total Revenue, B2B Order count, Active Distributors (with High-Frequency counts), Pending Queue Load, Completed Trips, Vehicle Tier breakdown, Top-Moving Products, and a filterable/sortable **Distributors Directory** (`DistributorsDirectoryScreen`) linking to full per-partner profiles & order histories (`DistributorDetailScreen`).

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`profiles`, `orders`)
* **Models:** `AnalyticsSummary`, `DistributorAnalytics`, `DistributorOrderSnapshot`

### ⚙️ Parameters, Getters & Methods
* `summary` (`AnalyticsSummary?`), `isLoading` (`bool`).
* `AnalyticsSummary` fields: `totalRevenue`, `totalOrders`, `totalDistributors`, `pendingQueueUnits`, `totalDispatches`, `topProducts`, `vehicleBreakdown`, `distributors`, getter `highFrequencyCount`.
* `DistributorAnalytics` fields & predicates:
  * Fields: `id`, `businessName`, `contactName`, `phone`, `gstNumber`, `address`, `totalOrders`, `totalPackages`, `totalUnits`, `totalSpent`, `lastOrderDate`, `topProducts`, `recentOrders`.
  * Computed Signals: `averageOrderValue`, `daysSinceLastOrder`, `isHighFrequency` (`>= 6 orders`), `isHighOrderValue` (`avg >= ₹50k` or `>= ₹3L total`), `isConsistentBuyer`, `isBulkVolume` (`>= 500 pkgs`), `isInactive` (`>= 10 days`).
* `loadAnalytics()` (`Future<void>`): Queries live `profiles` (`role = 'distributor'`) + `orders` when authenticated (`_tryLoadLiveFromSupabase`), falling back cleanly to curated preview data in offline/demo mode.

### 👥 Roles Allowed
* **Super Admin Only:** Mounted exclusively inside `AdminDashboardScreen` tab 4 (`Analytics`). Never exposed to Staff or Distributor UIs.

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + Super Admin JWT via `SupabaseService`.

### 🛡️ Security Score: **7 / 10**
* **Measures:** Strictly hidden from Staff & Distributor UI routes in `RoleRouterScreen`; queries require `sb.isAuthenticated`; Postgres RLS `profiles_select_policy` and `orders_select_policy` restrict cross-distributor reads to `is_staff_or_admin()`.
* **Possible Outer Attacks:**
  * Because `AuthService` still includes `switchDemoRole('super_admin')` for evaluation builds, anyone in demo preview can view the Analytics/Distributors fallback summary (must remove demo role switcher before final production handoff).
  * As order count grows, fetching all `orders` client-side (`_tryLoadLiveFromSupabase`) will become heavy — move roll-ups to a `SECURITY DEFINER` Postgres RPC / Edge Function restricted to `super_admin`.

---

➡️ **Next in Chain:** [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md)
