# 12. Edge Fn: Calculate Vehicle Fare (`calculate-vehicle-fare`)

* **⬅️ Previous:** [11. Cart Service](./11_cart_service.md)
* **➡️ Next:** [13. Quote Service](./13_quote_service.md)
* **📁 Source File:** `supabase_backend/supabase/functions/calculate-vehicle-fare/index.ts`

---

### 🎯 Why It Exists
* Server-side authoritative calculator that looks up real DB prices, active factory queue backlog (`order_items`), and `vehicle_tiers` table to compute trusted vehicle assignment, fare (with `distanceKm`), and lead days.

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`)
* **Package:** `@supabase/supabase-js`
* **DB Tables:** `products`, `order_items`, `orders`, `vehicle_tiers`

### ⚙️ Parameters, Getters & Methods
* Request Body (`CalculateFareRequest`):
  * `items` (`Array<{ productId: string, packages: number }>`): Required non-empty array.
  * `distanceKm` (`number`, default `15`): Adds `(distanceKm - 10) * per_km_rate` when `> 10`.
* Response JSON:
  * `summary`: `totalPackages`, `totalUnits`, `subtotalApprox`, `approxDeliveryFare`, `grandTotalApprox`, `hasMadeToOrder`, `leadDays`, `estimatedDispatchDate`.
  * `vehicleTier`: `id`, `name`, `baseFare`, `minPackages`, `maxPackages`, `description`.
  * `items`: Evaluated per-item array with `isBelowThreshold`, `isCapExceeded` (always `false` — order caps removed), `isMadeToOrder`, `currentReadyStock`.

### 👥 Roles Allowed
* Intended for **Authenticated Distributors / Staff / Admin**, **currently open to any caller with anon key** *(see Security audit below)*.

### 🔑 Keys & Secrets Required
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` *(Edge Function server environment)*.

### 🛡️ Security Score: **5 / 10**
* **Measures:** Reads canonical `unit_price` and `vehicle_tiers` directly from Postgres instead of trusting client prices; clamps `packages >= 1` (`Math.max(1, input.packages)`).
* **Possible Outer Attacks:**
  * **Missing Auth JWT Check:** Function uses `SUPABASE_SERVICE_ROLE_KEY` directly without checking `Authorization` header or calling `auth.getUser()` — anyone on the internet with the public `SUPABASE_ANON_KEY` can call this endpoint unauthenticated.
  * **Stock Leak (`currentReadyStock`):** Response line 121 returns `currentReadyStock: product.stock_quantity` in JSON, which leaks exact warehouse stock counts if called directly, violating the Distributor UI rule hiding exact numbers.
  * **Negative `distanceKm`:** Does not clamp `distanceKm < 0` (though `> 10` check prevents negative subtraction, negative values aren't rejected cleanly).

---

➡️ **Next in Chain:** [13. Quote Service](./13_quote_service.md)
