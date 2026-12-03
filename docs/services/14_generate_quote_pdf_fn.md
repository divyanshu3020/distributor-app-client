# 14. Edge Fn: Generate Quote PDF (`generate-quote-pdf`)

* **⬅️ Previous:** [13. Quote Service](./13_quote_service.md)
* **➡️ Next:** [15. Dispatch Service](./15_dispatch_service.md)
* **📁 Source File:** `supabase_backend/supabase/functions/generate-quote-pdf/index.ts`

---

### 🎯 Why It Exists
* Authoritative server-side quote generator: reads committed `orders` + `order_items`, recalculates 18% GST + freight fare, locks an official row in `public.quotations` using `service_role`, and outputs formatted invoice HTML.

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`)
* **Package:** `@supabase/supabase-js`
* **DB Tables:** `orders`, `order_items`, `profiles`, `vehicle_tiers`, `quotations`

### ⚙️ Parameters, Getters & Methods
* Request Body: `{ orderId: string }` (requires `Authorization: Bearer <jwt>`).
* Server Calculations:
  * `finalSubtotal`: Sum of `order_items.total_price`.
  * `vehicleFare`: `order.vehicle_fare_approx || vehicle_tier.base_fare`.
  * `taxAmount`: `(finalSubtotal + vehicleFare) * 0.18`.
  * `grandTotal`: `finalSubtotal + vehicleFare + taxAmount`.
* Action: Upserts `public.quotations` (`status: 'locked'`, conflict on `order_id`) and returns `{ quotation, invoiceHtml, summary }`.

### 👥 Roles Allowed
* **Authenticated Users** *(JWT checked via `userClient.auth.getUser()`)* — though **see ownership audit below**.

### 🔑 Keys & Secrets Required
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` *(Server environment only)*.

### 🛡️ Security Score: **7 / 10**
* **Measures:** Enforces Supabase JWT verification (`401` on missing/invalid token); recalculates GST and totals on the server; enforces `status: 'locked'` via `service_role`.
* **Possible Outer Attacks:**
  * **Missing Order Ownership Check (IDOR):** After verifying `user` exists, it queries `orders` with `SUPABASE_SERVICE_ROLE_KEY` **without checking** `order.distributor_id === user.id || isStaffOrAdmin`. Any authenticated user who guesses another user's `orderId` UUID can generate/read that order's HTML invoice.
  * **HTML Injection (XSS) in `invoiceHtml`:** Interpolates `distributorName`, `product_name`, etc. directly into HTML template strings without HTML escaping if rendered in an unsanitized webview.

---

➡️ **Next in Chain:** [15. Dispatch Service](./15_dispatch_service.md)
