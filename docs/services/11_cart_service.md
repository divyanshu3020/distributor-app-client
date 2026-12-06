# 11. Cart Service (`CartService`)

* **⬅️ Previous:** [10. Date Formatter](./10_date_formatter.md) *(consumes [05. Inventory](./05_inventory_service.md) & [08. Pricing Calculator](./08_pricing_calculator.md))*
* **➡️ Next:** [12. Edge Fn: Calculate Vehicle Fare](./12_calculate_vehicle_fare_fn.md) *(and [13. Quote Service](./13_quote_service.md))*
* **📁 Source Files:** `flutter_client/lib/features/ordering_vehicles/services/cart_service.dart`, `cart_item.dart`, `app_order.dart`

---

### 🎯 Why It Exists
* Manages live cart packages, predicts vehicle tier & freight automatically by total packages (*katte*), computes dynamic dispatch dates, and commits orders + initial quotations (distributor order caps removed to support unlimited high-frequency production).

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService`, `PricingCalculator`, `Product`, `CartItem`
* **DB Tables:** `orders`, `order_items`, `quotations`

### ⚙️ Parameters, Getters & Methods
* State Getters: `items`, `itemList`, `isEmpty`, `itemCount`, `totalPackages`, `totalUnits`, `subtotalApprox`, `hasMadeToOrder`, `isPlacingOrder`, `orderError`.
* `estimatedDispatchDate` (`DateTime`): `+1 day` if ready stock; `2 + floor(totalUnits / 200)` days if any item is made-to-order.
* `predictedVehicle` (`VehiclePrediction`): Matches `totalPackages` to 5 tiers (`1–25` Auto ₹350, `26–60` Tempo ₹850, `61–100` Bolero ₹1,600, `101–220` Truck ₹3,200, `221+` Heavy Container ₹5,800).
* `pricing` (`PricingBreakdown`) & `grandTotalApprox` (`double`): Computed via `PricingCalculator.compute(...)`.
* `addItem(Product, int packages)`, `updatePackages(String productId, int packages)`, `removeItem(String productId)`, `clearCart()`.
* `validateCaps()` (`List<String>`): Always returns `const []` (distributor order caps removed).
* `placeOrder({required String distributorId, String? deliveryNotes})`:
  * Snapshots `pricing`, `totalPackages`, `totalUnits`, and items **before** clearing cart.
  * Attempts Supabase inserts (`orders` $\rightarrow$ `order_items` $\rightarrow$ `quotations`); falls back gracefully to offline quote map if DB insert fails (e.g., demo user UUID).

### 👥 Roles Allowed
* **Distributor:** Primary user placing B2B orders. *(Super Admin / Staff can preview in Demo switcher.)*

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + user session via `SupabaseService`.

### 🛡️ Security Score: **5 / 10** *(Client-Side Pricing Trust Risk)*
* **Measures:** Snapshots order values prior to cart reset; Postgres RLS `orders_insert_policy` scopes `distributor_id = auth.uid()`; masks internal DB exceptions in `_orderError`.
* **Possible Outer Attacks:**
  * **Client Price/Fare Tampering (Important):** `placeOrder` currently inserts `subtotal_approx`, `vehicle_fare_approx`, `total_approx`, and `quotations.grand_total` calculated **on the client** directly into Supabase tables instead of invoking server Edge Functions (`calculate-vehicle-fare` & `generate-quote-pdf`). An attacker with a valid Distributor JWT can bypass the Flutter UI via REST API and submit manipulated low prices/fares unless server triggers/Edge Functions enforce canonical pricing.
  * **Offline Fallback Masking:** Catching DB errors and returning a local quote map helps demo flow, but in production could let a failed order look "confirmed" locally without DB persistence if network fails.

---

➡️ **Next in Chain:** [12. Edge Fn: Calculate Vehicle Fare](./12_calculate_vehicle_fare_fn.md)
