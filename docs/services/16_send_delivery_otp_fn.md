# 16. Edge Fn: Send Delivery OTP (`send-delivery-otp`)

* **⬅️ Previous:** [15. Dispatch Service](./15_dispatch_service.md)
* **➡️ Next:** [17. Edge Fn: Verify Delivery OTP](./17_verify_delivery_otp_fn.md)
* **📁 Source File:** `supabase_backend/supabase/functions/send-delivery-otp/index.ts`

---

### 🎯 Why It Exists
* Triggered when Distributor taps **"Acknowledge Arrival"**: generates a cryptographically random 6-digit OTP, stores only its salted SHA-256 hash + 5-minute expiry in `orders`, and texts the OTP to the **driver's phone** (never shown to the distributor).

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`, `crypto.getRandomValues`, `crypto.subtle.digest`)
* **Package:** `@supabase/supabase-js`
* **External SMS API:** MSG91 (`https://control.msg91.com/api/v5/otp`)
* **DB Tables:** `orders`, `profiles`, `notifications`

### ⚙️ Parameters, Getters & Methods
* Request Body: `{ orderId: string }` (requires `Authorization` JWT).
* Checks: Auth user must be `order.distributor_id` OR `super_admin`/`staff`; order status must be `'dispatched'` or `'out_for_delivery'`; `order.driver_phone` must exist.
* Stores in `orders`: `delivery_otp_hash`, `delivery_otp_expires_at`, `arrival_acknowledged_at`, `status: 'out_for_delivery'`.
* Helper: `maskPhoneNumber(phone)` returns masked digits (`+91****321`).
* Response: `{ success: true, message, driverPhoneMasked, expiresAt }` (never returns plaintext OTP).

### 👥 Roles Allowed
* **Distributor (Order Owner)**, **Staff**, or **Super Admin** (`403` for other users).

### 🔑 Keys & Secrets Required *(Supabase Edge Function Secrets)*
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`
* `OTP_SMS_PROVIDER` (`msg91`), `OTP_SMS_API_KEY`, `OTP_SMS_SENDER_ID`, `OTP_EXPIRY_SECONDS` (`300`)

### 🛡️ Security Score: **8 / 10**
* **Measures:**
  * Uses CSPRNG `crypto.getRandomValues` (not `Math.random()`).
  * Never stores or returns plaintext OTP — only salted SHA-256 hash (`${otp}_${orderId}_bhagwati_salt`) and masked phone number.
  * Strict ownership + role + order-state (`dispatched`/`out_for_delivery`) validation before issuing OTP.
* **Possible Outer Attacks:**
  * **SMS Bombing / Resend Spam:** No cooldown/rate-limit between repeated taps on "Acknowledge Arrival" — a user could trigger repeated SMS sends to the driver's phone.
  * **Static Salt String:** Uses predictable `_bhagwati_salt` suffix instead of a server secret pepper (`OTP_HASH_PEPPER`), though `orderId` uniqueness mitigates rainbow tables across orders.
  * **Console Log Leak:** Logs plaintext OTP in Supabase Edge Function server logs (`console.log`) — remove verbose OTP logging in production.

---

➡️ **Next in Chain:** [17. Edge Fn: Verify Delivery OTP](./17_verify_delivery_otp_fn.md)
