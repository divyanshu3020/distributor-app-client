# 06. Media Upload Service (`MediaUploadService`)

* **⬅️ Previous:** [05. Inventory Service](./05_inventory_service.md)
* **➡️ Next:** [07. Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md)
* **📁 Source Files:** `flutter_client/lib/core/services/media_upload_service.dart`, `flutter_client/lib/core/widgets/product_image_box.dart`

---

### 🎯 Why It Exists
* Handles on-device image picking + compression (`max 1024x1024`, quality `80%`, `2 MB` hard cap) on Android & iOS Safari PWA, saves unsaved/failed photo drafts locally (`SharedPreferences` / Web `localStorage`) for zero-loss **Retry Upload**, uploads directly to Cloudflare R2 via short-lived presigned URLs, and runs post-DB cleanup safely.

### 📦 Dependencies
* **Packages:** `image_picker`, `http`, `shared_preferences`, `dart:convert`, `dart:typed_data`
* **Internal:** `SupabaseService` (`isInitialized`, `isAuthenticated`, `client.functions`), [`ErrorMapper`](./23_error_mapper.md)

### ⚙️ Parameters, Getters & Methods
* `maxFileSizeBytes = 2 * 1024 * 1024` (`2 MB` client-side cap).
* `PickedMediaFile` (`bytes`, `contentType`, `fileName`, getter `sizeInKb`): Cross-platform in-memory image wrapper (`dart:io`-free).
* `MediaUploadException(message)`: Mapped, non-technical error shown with Retry button in UI.
* `pickCompressedImage({ImageSource source = ImageSource.gallery})`: Picks from Camera/Gallery, compresses (`1024px`, `80%`), validates `<= 2 MB`, detects MIME (`webp`/`png`/`jpeg`).
* `savePendingDraft(String draftKey, PickedMediaFile)` / `loadPendingDraft(draftKey)` / `clearPendingDraft(draftKey)`: Persists base64 photo draft in `SharedPreferences` (Android native / Web `localStorage`) so failed uploads are never lost and restore automatically on reopen.
* `uploadProductImage({required String productId, required PickedMediaFile media})`: Requests `presign_put` (passing `fileSizeBytes`), `HTTP PUT`s bytes with 30s timeout, returns CDN URL **without deleting old photo yet**.
* `confirmMediaReplace({required String productId, required String? oldImageUrl})`: Called by `InventoryService` **only after** Postgres saves new `image_url`.
* `deleteProductMedia(String? imageUrl)`: Admin-only cleanup when deleting a product.

### 👥 Roles Allowed
* **Super Admin & Staff:** Pick, save draft, upload, and trigger verified `confirm_replace` cleanup.
* **Super Admin Only:** Permanent `delete_object` media deletion.
* **Distributor:** Blocked (UI restricted + rejected by Edge Function).

### 🔑 Keys & Secrets Required
* **Zero R2 Keys in Client!** Uses user's Supabase JWT to request temporary 120s signed URLs.

### 🛡️ Security Score: **9 / 10**
* **Measures:**
  * Zero R2 secrets in APK/PWA; active Supabase Auth session enforced.
  * Safe **Upload $\rightarrow$ Save DB $\rightarrow$ Delete Old** order prevents broken catalog links if upload/save fails or user cancels.
  * Client + server `2 MB` byte cap + strict MIME verification (`jpeg`/`png`/`webp`).
  * `ErrorMapper.mapMediaError` hides Cloudflare/R2/network internals behind plain user guidance (`"Uploading failed. Please check your internet connection and tap Retry."`).
* **Possible Outer Attacks:**
  * Draft images temporarily sit in local device storage (`SharedPreferences` / browser `localStorage`) until uploaded or discarded (low risk; non-PII catalog photos, max 2 MB).
  * If R2 bucket CORS uses `*`, tighten `AllowedOrigins` to your exact PWA domain in production.

---

➡️ **Next in Chain:** [07. Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md)
