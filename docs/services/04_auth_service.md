# 04. Auth Service (`AuthService`)

* **⬅️ Previous:** [03. License Service](./03_license_service.md)
* **➡️ Next:** [05. Inventory Service](./05_inventory_service.md)
* **📁 Source Files:** `flutter_client/lib/features/auth_rbac/services/auth_service.dart`, `flutter_client/lib/features/auth_rbac/models/user_profile.dart`

---

### 🎯 Why It Exists
* Manages user login, sign-out, and profile/role loading (`super_admin`, `staff`, `distributor`) so `RoleRouterScreen` routes users to the matching dashboard.

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`isInitialized`, `currentUser`, `profiles`, `client.auth`), `UserProfile`, [`ErrorMapper`](./23_error_mapper.md)

### ⚙️ Parameters, Getters & Methods
* `currentProfile` (`UserProfile?`): Holds `id`, `email`, `fullName`, `phone`, `role`, `businessName`, `gstNumber`, `address`, `fcmToken`, `createdAt`.
* `isAuthenticated` (`bool`), `isLoading` (`bool`), `errorMessage` (`String?`).
* `_initializeAuth()` (`Future<void>`): Fetches real profile if Supabase Auth session exists; otherwise defaults to `_setDemoUser('distributor')`.
* `fetchProfile(String userId)` (`Future<void>`): Loads row from `public.profiles` by `id`.
* `signInWithEmail(String email, String password)` (`Future<bool>`): Calls `sb.client.auth.signInWithPassword(...)` when initialized, else falls back to demo role matching by email keyword.
* `switchDemoRole(String role)` (`void`): Switches in-memory `_currentProfile` between `'super_admin'`, `'staff'`, `'distributor'`.
* `signOut()` (`Future<void>`): Calls Supabase `auth.signOut()` and clears `_currentProfile`.

### 👥 Roles Allowed
* **All Roles:** Entry gateway assigning `super_admin`, `staff`, or `distributor` views.

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` via `SupabaseService`. No extra secrets.

### 🛡️ Security Score: **4 / 10** *(Because Demo Mode & Role Switcher are enabled)*
* **Measures:** Real Supabase Auth password verification when logged in via email; Postgres `guard_profile_role_update` trigger blocks users from escalating their own DB `role`; `profiles_select_policy` limits profile reads; [`ErrorMapper`](./23_error_mapper.md) sanitizes login/profile errors before UI display.
* **Possible Outer Attacks:**
  * **CRITICAL FOR PRODUCTION:** `switchDemoRole(...)` and auto-login as demo distributor in `_initializeAuth()` allow anyone in evaluation builds to switch their UI to **Super Admin Console** or **Staff Portal** locally. *(DB RLS still blocks unauthenticated writes if RLS is active, but UI screens/analytics become visible.)*
  * **Mitigation before Final Production Handoff:** Remove `_setDemoUser`, `switchDemoRole`, and the TopBar role-switcher icon so login strictly requires real Supabase Auth credentials.

---

➡️ **Next in Chain:** [05. Inventory Service](./05_inventory_service.md)
