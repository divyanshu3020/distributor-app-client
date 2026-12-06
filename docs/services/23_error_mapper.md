# 23. Error Mapper (`ErrorMapper`)

* **⬅️ Previous:** [22. Kill-Switch Ops Scripts](./22_kill_switch_scripts.md)
* **➡️ Next (Closes the Loop):** [00. Service Index](./00_INDEX.md) *(used across [04. Auth](./04_auth_service.md), [05. Inventory](./05_inventory_service.md), [06. Media Upload](./06_media_upload_service.md), [15. Dispatch](./15_dispatch_service.md))*
* **📁 Source File:** `flutter_client/lib/core/utils/error_mapper.dart`

---

### 🎯 Why It Exists
* Central translation layer converting raw exceptions (network timeouts, CORS/HTTP status codes, Postgres constraints, Edge Function error codes) into clear, non-technical user messages so internal infrastructure (`Cloudflare`, `R2`, `Supabase`, `Postgres`, stack traces) is never leaked on screen.

### 📦 Dependencies
* Zero external packages (pure Dart utility).

### ⚙️ Parameters, Getters & Methods
* `mapMediaError(Object error)` (`String`): Translates `FILE_TOO_LARGE`/`413`, `INVALID_MIME_TYPE`, `RATE_LIMITED`/`429`, `401`, `403`, `R2_NOT_CONFIGURED`/`503`, `5xx`, and network errors into retry-ready user messages.
* `mapInventoryError(Object error)` (`String`): Translates duplicate SKU (`23505`), RLS/permission denials (`42501`/`Access Denied`), and network errors.
* `mapAuthError(Object error)` (`String`): Translates invalid credentials, unconfirmed email, login `429` throttling, and connection errors.
* `mapDispatchError(Object error)` (`String`): Translates invalid/expired OTP, dispatch-state preconditions, and network errors.
* `_isNetworkError(String upperMsg)` (`bool`): Matches `SocketException`, `ClientException`, `TimeoutException`, `Failed host lookup`, `XMLHttpRequest`, and `Failed to fetch`.

### 👥 Roles Allowed
* **All Roles:** Presentation-safe error sanitizer invoked inside services before setting UI error state.

### 🔑 Keys & Secrets Required
* None.

### 🛡️ Security Score: **9 / 10**
* **Measures:** Eliminates accidental disclosure of stack traces, DB table/column names, R2 endpoints, and server URLs in production UI; raw details remain logged internally via `debugPrint` only.
* **Possible Outer Attacks:**
  * Negligible attack surface; ensure any new service added later routes `catch (e)` through `ErrorMapper` instead of assigning raw `e.toString()` to user-visible error getters.

---

🔄 **Loop Complete — Back to Start:** [00. Service Index](./00_INDEX.md)
