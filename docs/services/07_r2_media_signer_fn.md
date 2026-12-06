# 07. Edge Fn: R2 Media Signer (`r2-media-signer`)

* **⬅️ Previous:** [06. Media Upload Service](./06_media_upload_service.md)
* **➡️ Next:** [08. Pricing Calculator](./08_pricing_calculator.md)
* **📁 Source Files:** `supabase_backend/supabase/functions/r2-media-signer/index.ts`, `supabase_backend/supabase/migrations/20261205000000_media_rate_limit.sql`

---

### 🎯 Why It Exists
* Server-side security broker running on Deno. Enforces JWT role checks, `2 MB` size & MIME validation, per-user DB rate limiting (`15 req / 10 min`), issues 120-second **AWS SigV4 Presigned `PUT` URLs**, verifies DB updates before deleting replaced images (`confirm_replace`), and sweeps orphan R2 objects (`reconcile_orphans`).

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`, WebCrypto `crypto.subtle`)
* **Package:** `@supabase/supabase-js`
* **DB Tables:** `profiles`, `products`, `media_upload_requests` (RLS-locked to `service_role`)
* **Storage Target:** Cloudflare R2 S3 Endpoint (`<R2_ACCOUNT_ID>.r2.cloudflarestorage.com`)

### ⚙️ Parameters, Getters & Methods
* Request Body (`SignerRequest`):
  * `action`: `'presign_put'` | `'confirm_replace'` | `'delete_object'` | `'reconcile_orphans'`
  * `productId`, `fileName`, `contentType`, `fileSizeBytes`, `objectKey`, `oldPublicUrl`.
* Actions:
  * `presign_put`: Checks rate limit (`429 RATE_LIMITED`), verified MIME (`jpeg`/`png`/`webp`), size (`1 .. 2,097,152` bytes $\rightarrow$ `413 FILE_TOO_LARGE`), signs 120s `PUT` URL (does **not** delete old image yet).
  * `confirm_replace`: Queries Postgres `products.image_url` for `productId` and verifies `image_url !== oldPublicUrl` (`409` if still active) before deleting replaced R2 object.
  * `delete_object`: Super Admin only (`403` for Staff) permanent delete.
  * `reconcile_orphans`: Super Admin only (`list-type=2` S3 XML scan on `products/` vs active DB `image_url` rows; deletes unreferenced objects older than 1 hour).

### 👥 Roles Allowed
* `presign_put` & `confirm_replace`: **Super Admin** & **Staff** (`profiles.role IN ('super_admin', 'staff')`).
* `delete_object` & `reconcile_orphans`: **Super Admin Only** (`403` for Staff/Distributor).

### 🔑 Keys & Secrets Required *(Set in Supabase Dashboard → Edge Functions → Secrets)*
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`
* `R2_ACCOUNT_ID`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`, `R2_BUCKET_NAME`, `R2_PUBLIC_URL`

### 🛡️ Security Score: **9 / 10**
* **Measures:**
  * Verifies live Supabase Auth JWT + server-side `profiles.role`.
  * Per-user sliding-window rate limit (`15` uploads per `10 min`) persisted in `media_upload_requests` across all Edge isolates.
  * Verifies DB state (`confirm_replace`) before deleting replaced images so Staff cannot wipe live catalog photos.
  * Hard `2 MB` size validation, strict MIME allow-list, derived extensions, path-traversal guard (`extractProductKey`), and 120s expiry.
* **Possible Outer Attacks:**
  * Presigned URL does not bake `content-length` into `X-Amz-SignedHeaders` (to preserve Flutter Web/iOS Safari compatibility since browsers block setting `Content-Length`), so a compromised client tampering between `presign_put` and `PUT` could send a different byte size unless an R2 bucket rule or Cloudflare Worker proxy enforces payload size at edge.

---

➡️ **Next in Chain:** [08. Pricing Calculator](./08_pricing_calculator.md)
