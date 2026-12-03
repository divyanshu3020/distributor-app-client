# 20. Edge Fn: Push Notifications (`push-notifications`)

* **⬅️ Previous:** [19. Notification Service](./19_notification_service.md)
* **➡️ Next:** [21. Analytics Service](./21_analytics_service.md)
* **📁 Source File:** `supabase_backend/supabase/functions/push-notifications/index.ts`

---

### 🎯 Why It Exists
* Central server dispatcher for order lifecycle alerts (`confirmed`, `in_production`, `packing`, `dispatched`, `out_for_delivery`, `delivered`) and Zomato-style broadcast reorder nudges stored in `notifications` (and ready for FCM APNs/Android delivery).

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`)
* **Package:** `@supabase/supabase-js`
* **DB Tables:** `profiles`, `notifications`

### ⚙️ Parameters, Getters & Methods
* Request Body (`PushNotificationPayload`):
  * `type`: `'stage_update'` | `'reorder_nudge'` | `'announcement'` | `'manual'`
  * Optional Fields: `userId`, `orderId`, `orderNumber`, `stage`, `driverPhone`, `vehicleNumber`, `customTitle`, `customBody`, `productName`.
* Behavior: Selects notification template (or `customTitle`/`customBody`), resolves either single `userId` or broadcasts to all rows where `profiles.role == 'distributor'`, and bulk-inserts into `public.notifications`.

### 👥 Roles Allowed
* Intended for **Super Admin**, **Staff**, or **Server Calls** — **currently NO JWT/role check inside handler** *(see Security audit)*.

### 🔑 Keys & Secrets Required
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`
* Optional FCM: `FCM_PROJECT_ID` *(real FCM HTTP dispatch stubbed behind config check)*.

### 🛡️ Security Score: **4 / 10** *(Critical Missing Auth Check)*
* **Measures:** Runs with `service_role` in isolated Deno container; formats stage templates cleanly.
* **Possible Outer Attacks:**
  * **CRITICAL — Unauthenticated Broadcast Spoofing:** The function **does NOT check `Authorization` header, JWT validity, or user role**! Anyone on the internet who knows your Supabase URL + public `SUPABASE_ANON_KEY` can `POST` `{ type: "manual", customTitle: "...", customBody: "..." }` (omitting `userId`) and spam **every distributor** in `public.profiles` with arbitrary fake push/in-app notifications!
  * **Fix Required Before Launch:** Require `Authorization` Bearer JWT + verify `profiles.role IN ('super_admin', 'staff')` (exact same guard pattern as `r2-media-signer`).

---

➡️ **Next in Chain:** [21. Analytics Service](./21_analytics_service.md)
