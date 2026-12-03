# 07. Edge Fn: R2 Media Signer (`r2-media-signer`)

* **⬅️ Previous:** [06. Media Upload Service](./06_media_upload_service.md)
* **➡️ Next:** [08. Pricing Calculator](./08_pricing_calculator.md)
* **📁 Source File:** `supabase_backend/supabase/functions/r2-media-signer/index.ts`

---

### 🎯 Why It Exists
* Server-side security broker running on Deno. Verifies Supabase JWT & role, then generates short-lived (120-second) **AWS SigV4 Presigned `PUT` URLs** and performs R2 `DELETE` cleanup without ever leaking Cloudflare R2 keys to mobile/web clients.

### 📦 Dependencies
* **Runtime:** Deno (`std/http/server.ts`, WebCrypto `crypto.subtle`)
* **Package:** `@supabase/supabase-js`
* **Storage Target:** Cloudflare R2 S3 Endpoint (`<R2_ACCOUNT_ID>.r2.cloudflarestorage.com`)

### ⚙️ Parameters, Getters & Methods
* Request Body (`SignerRequest`):
  * `action`: `'presign_put'` | `'delete_object'`
  * `productId` (`string?`): Sanitized via regex `[^a-zA-Z0-9_-]` for path safety.
  * `fileName` (`string?`): Original filename metadata.
  * `contentType` (`string?`): Strict allow-list (`image/jpeg`, `image/png`, `image/webp`).
  * `objectKey` / `oldPublicUrl` (`string?`): Old R2 path/URL to remove on replace/delete.
* Internal Helpers: `createPresignedPutUrl(...)`, `deleteR2Object(...)`, `getSigningKey(...)`, `hmacSha256(...)`, `sha256Hex(...)`.
* Responses: Returns `{ uploadUrl, publicUrl, objectKey, expiresInSeconds: 120 }`, or `503 R2_NOT_CONFIGURED` if R2 secrets aren't set yet.

### 👥 Roles Allowed
* `presign_put`: **Super Admin** & **Staff** (`profiles.role IN ('super_admin', 'staff')`).
* `delete_object`: **Super Admin Only** (returns `403` for Staff/Distributor).

### 🔑 Keys & Secrets Required *(Set in Supabase Dashboard → Edge Functions → Secrets)*
* `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` *(Auto-provided by Supabase)*
* `R2_ACCOUNT_ID`
* `R2_ACCESS_KEY_ID`
* `R2_SECRET_ACCESS_KEY`
* `R2_BUCKET_NAME` *(e.g. `bhagwati-media`)*
* `R2_PUBLIC_URL` *(e.g. `r2.dev` URL or custom CDN domain)*

### 🛡️ Security Score: **9 / 10**
* **Measures:**
  * Verifies live Supabase Auth user + server-side `profiles.role` lookup (cannot be spoofed from client).
  * Strict MIME allow-list prevents uploading HTML/JS/executables to R2.
  * Regex-sanitized `productId` + prefix guard (`startsWith("products/")`) blocks path-traversal deletion attacks.
  * Presigned URLs expire in **120 seconds** and are locked to exact `content-type` & object key.
* **Possible Outer Attacks:**
  * No server-side `Content-Length` max-byte constraint inside the SigV4 query signature (a compromised Staff token could `PUT` a larger binary up to R2's limit — mitigated by setting bucket lifecycle rules/size rules or adding `x-amz-content-length-range` if needed).
  * No rate-limiting on `presign_put` per user (a malicious Staff account could spam uploads).

---

➡️ **Next in Chain:** [08. Pricing Calculator](./08_pricing_calculator.md)
