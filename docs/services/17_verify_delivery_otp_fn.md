# 17. Edge Fn: Verify Delivery OTP (`verify-delivery-otp`)

* **⬅️ Previous:** [16. Edge Fn: Send Delivery OTP](./16_send_delivery_otp_fn.md)
* **➡️ Next:** [18. Announcement Service](./18_announcement_service.md)
* **📁 Source File:** `supabase_backend/supabase/functions/verify-delivery-otp/index.ts`

---

### 🎯 Why It Exists
* Completes the physical delivery handshake: verifies the 6-digit OTP spoken verbally by the driver, transitions the order to `delivered`, wipes OTP hash (single-use), and dispatches handover clearance SMS to the driver.

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`, `crypto.subtle.digest`)
* **Package:** `@supabase/supabase-js`
* **External SMS API:** MSG91 (`https://control.msg91.com/api/v5/flow`)
* **DB Tables:** `orders`, `profiles`, `notifications`

### ⚙️ Parameters, Getters & Methods
* Request Body: `{ orderId: string, otp: string }` (requires `Authorization` JWT).
* Validation Pipeline:
  1. Verifies user JWT & ownership (`order.distributor_id === user.id || isStaffOrAdmin`).
  2. Checks active `delivery_otp_hash` & `delivery_otp_expires_at` (`now <= expiry`).
  3. Re-hashes `${otp.trim()}_${orderId}_bhagwati_salt` with SHA-256 and matches stored hash.
* On Match: Updates `orders` (`status: 'delivered'`, `delivered_at`, clears `delivery_otp_hash: null`, `delivery_otp_expires_at: null`), sends clearance SMS to `driver_phone`, inserts completion notification.

### 👥 Roles Allowed
* **Distributor (Order Owner)**, **Staff**, or **Super Admin**.

### 🔑 Keys & Secrets Required
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `OTP_SMS_PROVIDER`, `OTP_SMS_API_KEY`.

### 🛡️ Security Score: **7 / 10**
* **Measures:** Strict ownership check; strict expiry check; clears `delivery_otp_hash` immediately upon success (prevents replay attacks).
* **Possible Outer Attacks:**
  * **Brute-Force Risk (No Attempt Counter):** A 6-digit code has 900,000 combinations and expires in 5 minutes (`300s`). Without a failed-attempt counter (e.g., max 5 wrong tries $\rightarrow$ invalidate OTP), an automated attacker holding a valid distributor session can rapidly guess codes over HTTP during the 5-minute window.
  * **String Hash Comparison:** Uses `!==` instead of constant-time comparison (low impact over HTTPS network jitter, but worth tightening).

---

➡️ **Next in Chain:** [18. Announcement Service](./18_announcement_service.md)
