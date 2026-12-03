# 02. Supabase Service (`SupabaseService`)

* **⬅️ Previous:** [01. Env Config](./01_env_config.md)
* **➡️ Next:** [03. License Service](./03_license_service.md)
* **📁 Source File:** `flutter_client/lib/core/services/supabase_service.dart`

---

### 🎯 Why It Exists
* Singleton gateway that initializes `Supabase.initialize(...)` once at app boot and exposes typed query builders for every Postgres table and Edge Function.

### 📦 Dependencies
* **Package:** `supabase_flutter`
* **Internal:** `Env` (`isConfigured`, `supabaseUrl`, `supabaseAnonKey`)

### ⚙️ Parameters, Getters & Methods
* `instance` (`SupabaseService`): Singleton accessor (`SupabaseService.instance`).
* `isInitialized` (`bool`): True when `Env.isConfigured` succeeded and `_client` is ready.
* `client` (`SupabaseClient`): Active client instance; throws `StateError` if accessed before `init()`.
* `init()` (`Future<void>`): Initializes `Supabase` using `Env.supabaseUrl` & `Env.supabaseAnonKey`. Swallows init failures cleanly so offline demo fallback works.
* `profiles`, `products`, `vehicleTiers`, `orders`, `orderItems`, `quotations`, `announcements`, `notifications`, `inventoryLogs` (`SupabaseQueryBuilder`): Shortcuts to `client.from('<table_name>')`.
* `currentUser` (`User?`) & `isAuthenticated` (`bool`): Returns active Supabase Auth session state.

### 👥 Roles Allowed
* **All Roles:** Shared transport layer; actual permissions depend on the signed-in user's JWT + Postgres RLS policies.

### 🔑 Keys & Secrets Required
* Consumes `Env.supabaseUrl` + `Env.supabaseAnonKey` (passed from `.env`).

### 🛡️ Security Score: **7 / 10**
* **Measures:** Singleton prevents multiple uncoordinated clients; relies on official `supabase_flutter` TLS + JWT auto-refresh; safe `StateError` guard.
* **Possible Outer Attacks:**
  * When `isInitialized == true` but `isAuthenticated == false` (Demo Mode), queries run under the `anon` PostgreSQL role — any missing RLS guard on `anon` inserts/selects could be probed externally.
  * Direct table access without Edge Function validation allows attackers with an authenticated JWT to attempt direct API payloads unless blocked by RLS triggers.

---

➡️ **Next in Chain:** [03. License Service](./03_license_service.md)
