# 05. Inventory Service (`InventoryService`)

* **⬅️ Previous:** [04. Auth Service](./04_auth_service.md)
* **➡️ Next:** [06. Media Upload Service](./06_media_upload_service.md) *(and feeds [11. Cart Service](./11_cart_service.md))*
* **📁 Source Files:** `flutter_client/lib/features/inventory/services/inventory_service.dart`, `flutter_client/lib/features/inventory/models/product.dart`

---

### 🎯 Why It Exists
* Loads catalog products, handles category filtering, and executes role-restricted Product CRUD + stock updates across Admin, Staff, and Distributor screens.

### 📦 Dependencies
* **Package:** `uuid`
* **Internal:** `SupabaseService`, `MediaUploadService`, [`ErrorMapper`](./23_error_mapper.md), `Product`
* **DB Table:** `public.products` + migration `20261203000000_staff_crud_and_media.sql`

### ⚙️ Parameters, Getters & Methods
* `products` (`List<Product>`), `filteredProducts` (`List<Product>`), `categories` (`List<String>`), `selectedCategory` (`String`), `isLoading`, `errorMessage`.
* `loadProducts()`: Reads all products sorted by category/name; falls back to 12 local mock products if Supabase fails/unconfigured.
* `setCategory(String category)`: Updates active filter pill.
* `updateStockQuantity({required String productId, required int newQuantity, required String reason, required bool isStaff})`: Updates `stock_quantity` in DB (when authenticated) and local list.
* `updateProductPriceAndSettings({productId, newUnitPrice, lowStockThreshold, perDistributorMaxCap, globalQueueCap, leadDays})`: Admin-only pricing/cap settings updater.
* `createProduct({sku, name, category, description, unitPrice, unitsPerPackage, stockQuantity, lowStockThreshold, perDistributorMaxCap, globalQueueCap, productionLeadDaysPerBatch, imageUrl})`: Inserts new product (Admin + Staff).
* `updateProductDetails({productId, isSuperAdmin, name, category, description, unitsPerPackage, stockQuantity, imageUrl, clearImage, sku, unitPrice, lowStockThreshold, perDistributorMaxCap, globalQueueCap, productionLeadDaysPerBatch})`: Updates everything if `isSuperAdmin == true`; strips price/SKU/cap fields if Staff. Commits `products.image_url` to Postgres **first**, then triggers `MediaUploadService.confirmMediaReplace(...)` to safely clean up replaced R2 media.
* `updateProductImage({productId, imageUrl})`: Saves `products.image_url` first, then calls `confirmMediaReplace(...)` on replacement.
* `deleteProduct({required Product product, required bool isSuperAdmin})`: Deletes DB row + calls `MediaUploadService.deleteProductMedia(...)` (Super Admin only).

### 👥 Roles Allowed
* **Distributor:** Read-only (`loadProducts`, `setCategory`).
* **Staff:** Create, Read, Update (`stock_quantity`, `name`, `category`, `description`, `units_per_package`, `image_url`). **No Delete; no Price/SKU/Cap edits.**
* **Super Admin:** Full CRUD (including Delete & Pricing/Caps).

### 🔑 Keys & Secrets Required
* Uses `SUPABASE_URL` + `SUPABASE_ANON_KEY` + active user JWT for DB mutations.

### 🛡️ Security Score: **7 / 10**
* **Measures:**
  * DB RLS `products_delete_policy` blocks Staff/Distributor deletes at Postgres level.
  * DB trigger `guard_staff_product_updates()` rejects Staff `unit_price`, `sku`, `per_distributor_max_cap`, `global_queue_cap`, `low_stock_threshold`, and `production_lead_days_per_batch` changes even via raw API calls.
  * Client methods check `sb.isAuthenticated` before sending DB writes and map errors via `ErrorMapper.mapInventoryError(...)`.
  * **Save-Before-Delete Order:** Old R2 photos are only cleaned up via server-verified `confirm_replace` after Postgres updates succeed.
* **Possible Outer Attacks:**
  * Staff can `INSERT` a new product (`products_insert_policy`), so a malicious Staff user could create a dummy product with an arbitrary initial `unit_price` unless product approval workflow or Admin-only `INSERT` is enforced.
  * `updateStockQuantity` receives `reason`, which isn't inserted into `inventory_logs` directly by Dart (`audit_product_stock` DB trigger logs stock delta instead without client reason).

---

➡️ **Next in Chain:** [06. Media Upload Service](./06_media_upload_service.md)
