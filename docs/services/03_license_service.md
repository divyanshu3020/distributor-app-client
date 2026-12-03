# 03. License Service (`LicenseService`)

* **⬅️ Previous:** [02. Supabase Service](./02_supabase_service.md)
* **➡️ Next:** [04. Auth Service](./04_auth_service.md) *(and controlled remotely by [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md))*
* **📁 Source Files:** `flutter_client/lib/core/services/license_service.dart`, `flutter_client/lib/core/widgets/license_gate_screen.dart`

---

### 🎯 Why It Exists
* Protects developer commercial rights before final payment via two gates:
  1. Hardcoded offline trial expiration date (`Dec 15, 2026`).
  2. Remote kill-switch backed by Supabase (`APP_LICENSE_LOCK` row).

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`isInitialized`, `announcements`)

### ⚙️ Parameters, Getters & Methods
* `trialExpiryDate` (`DateTime`): Hardcoded `DateTime(2026, 12, 15, 23, 59, 59)`.
* `isLocked` (`bool`): If `true`, `LicenseGateScreen` blocks the entire app UI with the red suspension screen.
* `lockReason` (`String`): Reason message shown on the lock screen (either expiry text or remote `announcements.message`).
* `isChecking` (`bool`): Shows splash verification spinner while checking license on boot.
* `checkLicense()` (`Future<void>`): Runs on constructor & "Retry / Check Access" tap:
  * Step 1: Checks `DateTime.now().isAfter(trialExpiryDate)`.
  * Step 2: Queries `announcements` where `title == 'APP_LICENSE_LOCK'`; locks if `is_published == true`.

### 👥 Roles Allowed
* **All Roles:** Enforced globally above `RoleRouterScreen` before any role can access the app.

### 🔑 Keys & Secrets Required
* Client reads via `SUPABASE_ANON_KEY` (`SELECT` on public `announcements`).
* Remote trigger uses `SUPABASE_SERVICE_ROLE_KEY` via [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md) or Supabase SQL Editor.

### 🛡️ Security Score: **5 / 10**
* **Measures:** Instant remote kill-switch without needing an app update; offline fallback expiry stops non-network bypasses after trial ends.
* **Possible Outer Attacks:**
  * **Device Clock Tampering:** Step 1 uses local `DateTime.now()`. Changing the phone's system date back to an earlier date bypasses the offline date check (unless remote `APP_LICENSE_LOCK` is also set).
  * **Network Blocking + Reversing:** Blocking Supabase domain on firewall + rolling back phone date bypasses both checks; Web PWA source or APK can also be patched if someone decompiles the app (solution: remove trial gate only after payment, keep server-side enforcement if needed).
  * **Cache Delay:** Check only runs on startup or manual retry tap, not continuously mid-session.

---

➡️ **Next in Chain:** [04. Auth Service](./04_auth_service.md)
