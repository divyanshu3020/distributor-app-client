# 13. Quote Service (`QuoteService`)

* **⬅️ Previous:** [12. Edge Fn: Calculate Vehicle Fare](./12_calculate_vehicle_fare_fn.md)
* **➡️ Next:** [14. Edge Fn: Generate Quote PDF](./14_generate_quote_pdf_fn.md)
* **📁 Source Files:** `flutter_client/lib/features/quotes/services/quote_service.dart`, `quotation.dart`

---

### 🎯 Why It Exists
* Manages distributor Order & Quotation history (`OrdersQuotesScreen`) and builds/prints the executive A4 PDF quotation with vehicle icons and demo watermark on the client device.

### 📦 Dependencies
* **Packages:** `pdf`, `printing`, `flutter/services.dart` (`rootBundle`)
* **Assets:** `assets/vehicles/{ape,ace,bolero,eicher}.png`
* **Internal:** `SupabaseService` (`orders`, `quotations`), `Quotation`, `AppOrder`

### ⚙️ Parameters, Getters & Methods
* `quotes` (`List<Quotation>`), `orders` (`List<AppOrder>`), `isLoading` (`bool`).
* `addLocalOrder(AppOrder)` / `addLocalQuote(Quotation)`: Instant UI sync right after order placement.
* `loadAll(String distributorId)`: Runs `loadDistributorQuotes` & `loadDistributorOrders` in parallel.
* `getQuoteForOrder(String orderId)` (`Future<Quotation?>`): Single quote lookup by `order_id`.
* `getVehicleAsset(String name)` (`String`): Maps tier keyword to `ape.png`, `ace.png`, `bolero.png`, or `eicher.png`.
* `generateAndPrintPdf({quoteNumber, orderNumber, distributorName, distributorGst, distributorAddress, vehicleTier, subtotal, vehicleFare, taxAmount, grandTotal, totalPackages})`: Renders formatted PDF via `Printing.layoutPdf(...)`.

### 👥 Roles Allowed
* **Distributor:** Reads own quotes/orders; generates/prints PDF invoices.
* **Super Admin / Staff:** Can view all quotes/orders via RLS (`quotations_select_policy`).

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + user JWT via `SupabaseService`.

### 🛡️ Security Score: **6 / 10**
* **Measures:** `quotations_select_policy` restricts rows to `distributor_id = auth.uid() OR is_staff_or_admin()`; `quotations_insert_policy` restricts direct DB inserts to `staff`/`super_admin`/`service_role`.
* **Possible Outer Attacks:**
  * `generateAndPrintPdf(...)` takes raw numeric parameters (`subtotal`, `grandTotal`) from caller screen rather than re-verifying against signed DB rows; UI-only watermark can be bypassed if someone exports outside official flow.
  * When `orders`/`quotations` return empty in demo mode, fallback seeds local mock entries into state.

---

➡️ **Next in Chain:** [14. Edge Fn: Generate Quote PDF](./14_generate_quote_pdf_fn.md)
