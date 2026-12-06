# 15. Dispatch Service (`DispatchService`)

* **⬅️ Previous:** [14. Edge Fn: Generate Quote PDF](./14_generate_quote_pdf_fn.md)
* **➡️ Next:** [16. Edge Fn: Send Delivery OTP](./16_send_delivery_otp_fn.md)
* **📁 Source File:** `flutter_client/lib/features/dispatch_otp/services/dispatch_service.dart`

---

### 🎯 Why It Exists
* Bridges factory yard dispatch entry (Driver & Vehicle assignment by Staff/Admin) and physical warehouse arrival handshake (OTP dispatch & verification by Distributor).

### 📦 Dependencies
* **Packages:** `flutter/foundation.dart`
* **Internal:** `SupabaseService` (`orders`, `client.functions`), [`ErrorMapper`](./23_error_mapper.md)
* **Edge Functions Invoked:** `push-notifications`, `send-delivery-otp`, `verify-delivery-otp`

### ⚙️ Parameters, Getters & Methods
* `isLoading` (`bool`), `errorMessage` (`String?`).
* `assignDispatchDetails({orderId, driverName, driverPhone, vehicleNumber, expectedArrival, dispatchNotes})` (`Future<bool>`): Updates `orders` (`status: 'dispatched'`) and fires `push-notifications` (`stage: 'dispatched'`).
* `acknowledgeArrivalAndSendOtp(String orderId)` (`Future<Map<String, dynamic>?>`): Invokes `send-delivery-otp`; offline fallback returns simulated masked phone + `'demoOtp': '123456'`.
* `verifyOtpAndCompleteDelivery({required String orderId, required String otp})` (`Future<bool>`): Invokes `verify-delivery-otp`; offline fallback accepts any 6-digit string.

### 👥 Roles Allowed
* `assignDispatchDetails`: **Super Admin** & **Staff** (`StaffDispatchScreen`).
* `acknowledgeArrivalAndSendOtp` & `verifyOtpAndCompleteDelivery`: **Distributor** (order owner), **Staff**, or **Super Admin** (`DeliveryHandshakeScreen`).

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + user JWT.

### 🛡️ Security Score: **7 / 10**
* **Measures:** OTP generation, hashing, SMS dispatch, and verification live strictly inside server Edge Functions (`send-delivery-otp` / `verify-delivery-otp`), never in client code when connected; [`ErrorMapper`](./23_error_mapper.md) masks raw OTP/network error details in UI.
* **Possible Outer Attacks:**
  * **Postgres `orders_update_policy` Too Broad:** RLS allows `distributor_id = auth.uid()` to `UPDATE` `orders` with **no column guard** — a distributor attacking the REST API directly could send `UPDATE orders SET status = 'delivered'` skipping the OTP Edge Function entirely unless a column-guard trigger blocks distributor writes to `status` and `delivered_at`.
  * **Offline Demo Fallback:** When `sb.isInitialized == false`, any 6 digits verify locally.

---

➡️ **Next in Chain:** [16. Edge Fn: Send Delivery OTP](./16_send_delivery_otp_fn.md)
