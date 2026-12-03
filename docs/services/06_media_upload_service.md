# 06. Media Upload Service (`MediaUploadService`)

* **⬅️ Previous:** [05. Inventory Service](./05_inventory_service.md)
* **➡️ Next:** [07. Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md)
* **📁 Source File:** `flutter_client/lib/core/services/media_upload_service.dart`

---

### 🎯 Why It Exists
* Handles on-device image picking + compression (`max 1024x1024`, quality `80%`) on Android and iOS Safari PWA, then uploads compressed bytes directly to Cloudflare R2 via short-lived presigned URLs.

### 📦 Dependencies
* **Packages:** `image_picker`, `http`, `dart:typed_data`
* **Internal:** `SupabaseService` (`isInitialized`, `isAuthenticated`, `client.functions`)

### ⚙️ Parameters, Getters & Methods
* `PickedMediaFile` (`bytes`, `contentType`, `fileName`, getter `sizeInKb`): Holds in-memory compressed bytes safely across Mobile & Web (`dart:io`-free).
* `MediaUploadException(message)`: Typed error surfaced cleanly to Admin/Staff UI.
* `pickCompressedImage({ImageSource source = ImageSource.gallery})` (`Future<PickedMediaFile?>`): Opens Camera or Gallery, resizes to `1024x1024`, detects MIME (`image/webp`, `image/png`, `image/jpeg`), returns bytes.
* `uploadProductImage({required String productId, required PickedMediaFile media, String? oldImageUrl})` (`Future<String>`):
  1. Verifies `sb.isInitialized && sb.isAuthenticated`.
  2. Invokes Edge Function `r2-media-signer` (`action: 'presign_put'`).
  3. Sends binary `HTTP PUT` directly to Cloudflare R2 `uploadUrl` with `Content-Type`.
  4. Returns permanent `publicUrl` (CDN URL) to save in `products.image_url`.
* `deleteProductMedia(String? imageUrl)` (`Future<void>`): Best-effort invoke of `r2-media-signer` (`action: 'delete_object'`) when Admin deletes a product.

### 👥 Roles Allowed
* **Super Admin & Staff:** Pick & upload product images (`presign_put`).
* **Super Admin Only:** Permanent media deletion (`delete_object`).
* **Distributor:** Blocked (no access to Admin/Staff media UI + rejected by Edge Function).

### 🔑 Keys & Secrets Required
* **Zero R2 Keys in Client!** Client only uses user's Supabase JWT to ask the server presigner for a temporary URL.

### 🛡️ Security Score: **8 / 10**
* **Measures:** Zero Cloudflare R2 secrets exposed in APK/PWA; requires active authenticated Supabase session; forces MIME type check; deletes old image URL on replacement to avoid orphan bloat.
* **Possible Outer Attacks:**
  * Client relies on Edge Function URL signing — if an authorized Staff user pastes a malicious external URL manually into the fallback URL text box in UI, `ProductImageBox` loads it with `Image.network` (mitigated by strict Image widget rendering, not HTML evaluation).
  * If R2 bucket CORS allows `*`, unauthorized third-party websites cannot still `PUT` without a valid 120s SigV4 presigned signature, though restricting CORS `AllowedOrigins` to the exact PWA origin is recommended.

---

➡️ **Next in Chain:** [07. Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md)
