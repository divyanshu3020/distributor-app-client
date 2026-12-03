# 21. Analytics Service (`AnalyticsService`)

* **⬅️ Previous:** [20. Edge Fn: Push Notifications](./20_push_notifications_fn.md)
* **➡️ Next:** [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md)
* **📁 Source File:** `flutter_client/lib/features/analytics/services/analytics_service.dart`

---

### 🎯 Why It Exists
* Aggregates factory KPIs for Super Admin (`AdminAnalyticsScreen`): Total Revenue, B2B Order count, Pending Queue Load (`Anti-Mountain Backlog`), Completed Trips, Vehicle Tier breakdown, and Top-Moving Products.

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Models:** `AnalyticsSummary` (`totalRevenue`, `totalOrders`, `pendingQueueUnits`, `totalDispatches`, `topProducts`, `vehicleBreakdown`).

### ⚙️ Parameters, Getters & Methods
* `summary` (`AnalyticsSummary?`), `isLoading` (`bool`).
* `loadAnalytics()` (`Future<void>`): Loads KPI summary (`Future.delayed(300ms)` currently returning simulated executive roll-up data).

### 👥 Roles Allowed
* **Super Admin Only:** Mounted exclusively inside `AdminDashboardScreen` tab 4 (`Analytics`). Never exposed to Staff or Distributor UIs.

### 🔑 Keys & Secrets Required
* Currently none (simulated roll-up); live version would use `SupabaseService` + Admin JWT.

### 🛡️ Security Score: **5 / 10** *(UI-Gated Demo Implementation)*
* **Measures:** Strictly hidden from Staff & Distributor routes in `RoleRouterScreen`; exposes no sensitive raw customer PII.
* **Possible Outer Attacks:**
  * Because `AuthService` currently allows `switchDemoRole('super_admin')` during evaluation, anyone in demo mode can view the Analytics tab.
  * When migrated to live Supabase queries, raw aggregate queries must be wrapped in a `SECURITY DEFINER` RPC or Admin-only Edge Function so Distributors cannot query factory-wide revenue totals via PostgREST.

---

➡️ **Next in Chain:** [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md)
