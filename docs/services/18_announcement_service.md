# 18. Announcement Service (`AnnouncementService`)

* **⬅️ Previous:** [17. Edge Fn: Verify Delivery OTP](./17_verify_delivery_otp_fn.md)
* **➡️ Next:** [19. Notification Service](./19_notification_service.md) *(shares DB table `announcements` with [03. License Service](./03_license_service.md))*
* **📁 Source Files:** `flutter_client/lib/features/announcements/services/announcement_service.dart`, `announcement.dart`

---

### 🎯 Why It Exists
* Powers the Factory News & Updates feed (new molding lines, holiday closures, pricing guarantees) displayed to Distributors and managed by Super Admin.

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`announcements`), `Announcement`

### ⚙️ Parameters, Getters & Methods
* `announcements` (`List<Announcement>`), `isLoading` (`bool`).
* `loadAnnouncements()` (`Future<void>`): Loads rows ordered by `pinned DESC, created_at DESC`; falls back to 3 mock announcements offline.
* `createAnnouncement({required String title, required String message, required String category, required bool pinned})` (`Future<bool>`): Inserts published row into `announcements` and prepends locally.

### 👥 Roles Allowed
* **Read (`SELECT`):** All users (Distributors, Staff, Admin).
* **Write (`INSERT/UPDATE/DELETE`):** **Super Admin Only** (via `announcements_admin_manage` RLS policy).

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` (+ Super Admin JWT for creation).

### 🛡️ Security Score: **6 / 10**
* **Measures:** Postgres `announcements_admin_manage` blocks Distributors and Staff from inserting/modifying announcements on DB.
* **Possible Outer Attacks:**
  * `loadAnnouncements()` does **not** filter `.neq('title', 'APP_LICENSE_LOCK')` in its `.select()` query — if `APP_LICENSE_LOCK` is active and not hidden at query/RLS level, internal lock messages live in the same table as factory news.
  * `createAnnouncement` checks `if (sb.isInitialized)` instead of `sb.isInitialized && sb.isAuthenticated`, so an unauthenticated demo admin UI tap attempts a DB insert and triggers an RLS rejection unless logged in cleanly.

---

➡️ **Next in Chain:** [19. Notification Service](./19_notification_service.md)
