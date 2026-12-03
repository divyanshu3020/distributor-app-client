# 01. Env Config (`Env`)

* **⬅️ Previous:** *App Entry Point (`flutter_client/lib/main.dart` calls `Env.init()`)*
* **➡️ Next:** [02. Supabase Service](./02_supabase_service.md)
* **📁 Source File:** `flutter_client/lib/core/config/env.dart`

---

### 🎯 Why It Exists
* Loads runtime public configuration from bundled `.env` before Supabase or Firebase initialize.
* Prevents hardcoding environment endpoints directly inside Dart source classes.

### 📦 Dependencies
* **Package:** `flutter_dotenv`
* **Asset:** `flutter_client/.env` (registered in `pubspec.yaml` assets; generated from GitHub Secrets during CI builds)

### ⚙️ Parameters, Getters & Methods
* `init()` (`Future<void>`): Loads `.env`; catches missing-file errors silently so dev mode runs with placeholder defaults.
* `supabaseUrl` (`String`): Reads `SUPABASE_URL` from `.env` (fallback: placeholder URL).
* `supabaseAnonKey` (`String`): Reads `SUPABASE_ANON_KEY` from `.env` (fallback: placeholder string).
* `appEnv` (`String`): Reads `APP_ENV` (`development` or `production`).
* `firebaseProjectId` (`String`): Reads `FIREBASE_PROJECT_ID` (optional push notification config).
* `isConfigured` (`bool`): Checks that `supabaseUrl` and `supabaseAnonKey` are not default placeholders.

### 👥 Roles Allowed
* **All Roles / Unauthenticated Boot:** Runs once globally at startup before any user logs in.

### 🔑 Keys & Secrets Required
* `SUPABASE_URL` *(Public client endpoint)*
* `SUPABASE_ANON_KEY` *(Public anon key — safe only when Postgres RLS is enabled)*
* `APP_ENV`, `FIREBASE_PROJECT_ID`, `FCM_VAPID_KEY` *(Optional)*
* **CRITICAL:** Never store `SUPABASE_SERVICE_ROLE_KEY`, `R2_ACCESS_KEY_ID`, or `R2_SECRET_ACCESS_KEY` here (APK & PWA bundles are publicly inspectable).

### 🛡️ Security Score: **6 / 10**
* **Measures:** Separates secrets from Dart code; avoids crashing if `.env` is absent; keeps R2/service-role secrets out of client `.env`.
* **Possible Outer Attacks:**
  * Because `.env` is bundled inside the APK (`assets/.env`) and Web PWA JS assets, anyone who unzips the APK or opens browser DevTools can extract `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
  * Security relies **100% on Postgres RLS** — if any table lacks strict RLS, attackers can query it directly using the extracted anon key.

---

➡️ **Next in Chain:** [02. Supabase Service](./02_supabase_service.md)
