# 09. Currency Formatter (`CurrencyFormatter`)

* **⬅️ Previous:** [08. Pricing Calculator](./08_pricing_calculator.md)
* **➡️ Next:** [10. Date Formatter](./10_date_formatter.md)
* **📁 Source File:** `flutter_client/lib/core/utils/currency_formatter.dart`

---

### 🎯 Why It Exists
* Formats numeric monetary values cleanly in Indian Rupee (`en_IN` locale: lakhs/crores comma grouping like `₹1,48,500.00`).

### 📦 Dependencies
* **Package:** `intl` (`NumberFormat`)

### ⚙️ Parameters, Getters & Methods
* `format(num? amount, {bool showDecimals = true})` (`String`): Returns `₹0.00` if null, else formatted INR with 2 decimals or 0 decimals.
* `formatApprox(num? amount)` (`String`): Prefixes `~` (e.g. `~₹1,250.00`) for pre-order approximate disclosures.

### 👥 Roles Allowed
* **All Roles:** Presentation utility only.

### 🔑 Keys & Secrets Required
* None.

### 🛡️ Security Score: **9 / 10**
* **Measures:** Null-safe; pure formatting with zero I/O, state, or network surface.
* **Possible Outer Attacks:**
  * None directly (presentation layer only; cannot mutate financial values).

---

➡️ **Next in Chain:** [10. Date Formatter](./10_date_formatter.md)
