# 08. Pricing Calculator (`PricingCalculator`)

* **⬅️ Previous:** [07. Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md)
* **➡️ Next:** [09. Currency Formatter](./09_currency_formatter.md) *(and feeds [11. Cart Service](./11_cart_service.md) & [13. Quote Service](./13_quote_service.md))*
* **📁 Source File:** `flutter_client/lib/core/utils/pricing_calculator.dart`

---

### 🎯 Why It Exists
* Single source of truth for all client-side financial math (Goods Subtotal, Vehicle Freight, 18% GST, and Grand Total), preventing rounding or tax mismatches across Cart, Quote Preview, and PDF generation.

### 📦 Dependencies
* Zero external packages (pure Dart utility).

### ⚙️ Parameters, Getters & Methods
* `PricingBreakdown` (immutable result object):
  * `subtotal` (`double`): Cleaned goods subtotal.
  * `vehicleFare` (`double`): Cleaned freight charge.
  * `taxAmount` (`double`): `(subtotal + vehicleFare) * 0.18`.
  * `grandTotal` (`double`): `subtotal + vehicleFare + taxAmount`.
* `gstRate` (`const double = 0.18`): Standard 18% B2B GST rate.
* `compute({required double subtotal, required double vehicleFare})` (`PricingBreakdown`): Clamps negative inputs to `0.0` and returns exact breakdown.

### 👥 Roles Allowed
* **All Roles:** Pure math helper used across UI and services.

### 🔑 Keys & Secrets Required
* None.

### 🛡️ Security Score: **7 / 10** *(Safe utility, but client-side calculation)*
* **Measures:** Clamps negative numbers to `0.0` preventing negative credit exploits from bad inputs; eliminates divergent tax math across screens.
* **Possible Outer Attacks:**
  * Because `PricingCalculator` runs on the client device, a tampered client/APK or intercepted HTTP request can modify totals before DB insertion unless the backend re-calculates totals server-side (`generate-quote-pdf` / `calculate-vehicle-fare`).

---

➡️ **Next in Chain:** [09. Currency Formatter](./09_currency_formatter.md)
