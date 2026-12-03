# 10. Date Formatter (`DateFormatter`)

* **⬅️ Previous:** [09. Currency Formatter](./09_currency_formatter.md)
* **➡️ Next:** [11. Cart Service](./11_cart_service.md)
* **📁 Source File:** `flutter_client/lib/core/utils/date_formatter.dart`

---

### 🎯 Why It Exists
* Standardizes UTC-to-local date/time conversion and display strings across Order timelines, Quotations, Announcements, and Notifications.

### 📦 Dependencies
* **Package:** `intl` (`DateFormat`)

### ⚙️ Parameters, Getters & Methods
* `formatDate(DateTime? date)` (`String`): `dd MMM yyyy` (returns `'N/A'` if null).
* `formatDateTime(DateTime? date)` (`String`): `dd MMM yyyy, hh:mm a`.
* `formatTime(DateTime? date)` (`String`): `hh:mm a`.
* `formatFromIso(String? isoString)` (`String`): Safely parses ISO-8601 strings; returns original string on parse error instead of throwing.
* `formatDateTimeFromIso(String? isoString)` (`String`): ISO parser returning `dd MMM yyyy, hh:mm a`.

### 👥 Roles Allowed
* **All Roles:** Presentation utility only.

### 🔑 Keys & Secrets Required
* None.

### 🛡️ Security Score: **9 / 10**
* **Measures:** Safe try/catch parsing avoids app crashes from malformed API timestamps; converts UTC safely via `.toLocal()`.
* **Possible Outer Attacks:**
  * Negligible; relies on device local timezone accuracy for UI display only.

---

➡️ **Next in Chain:** [11. Cart Service](./11_cart_service.md)
