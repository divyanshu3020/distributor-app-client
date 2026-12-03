# 22. Kill-Switch Ops Scripts (`lock-app.ps1` / `unlock-app.ps1`)

* **⬅️ Previous:** [21. Analytics Service](./21_analytics_service.md)
* **➡️ Next (Closes the Loop):** [03. License Service](./03_license_service.md) & [00. Service Index](./00_INDEX.md)
* **📁 Source Files:** `scripts/lock-app.ps1`, `scripts/unlock-app.ps1`

---

### 🎯 Why It Exists
* One-click developer operational scripts to remotely suspend (`APP_LICENSE_LOCK`) or restore access across all installed Android APKs and the iOS/Web PWA via Supabase REST API.

### 📦 Dependencies
* **Runtime:** Windows PowerShell (`Invoke-RestMethod`)
* **Target Endpoint:** `<SUPABASE_URL>/rest/v1/announcements`
* **Local Cache File:** `scripts/.developer_key` *(gitignored secret file created on first interactive run)*

### ⚙️ Parameters, Getters & Methods
* `[string]$SecretKey` *(Optional CLI parameter; falls back to `scripts/.developer_key` or interactive `Read-Host` prompt)*.
* `lock-app.ps1`: `GET`s `announcements?title=eq.APP_LICENSE_LOCK`; updates (`PATCH`) `is_published = true` if present or inserts (`POST`) new lock row.
* `unlock-app.ps1`: `DELETE`s `announcements?title=eq.APP_LICENSE_LOCK` to restore access.

### 👥 Roles Allowed
* **Developer / Owner CLI Only:** Executed strictly from the developer's local workstation (or authenticated Supabase SQL Editor). Never bundled in client apps.

### 🔑 Keys & Secrets Required
* `SUPABASE_SERVICE_ROLE_KEY` (or Supabase Secret Key from **Dashboard → Project Settings → API Keys**) — cached locally in `scripts/.developer_key`.
* **CRITICAL:** Never commit `scripts/.developer_key` to Git. *(Already ensure `.developer_key` stays untracked/ignored!)*

### 🛡️ Security Score: **8 / 10**
* **Measures:** Uses Supabase Secret/Service Role key (bypassing RLS safely from trusted dev machine); saves key out-of-code in `.developer_key`; leaves zero lock credentials inside APK/PWA.
* **Possible Outer Attacks:**
  * **Git Commit Risk:** Notice `.gitignore` at repo root should explicitly ignore `scripts/.developer_key` and `*.developer_key` so you never accidentally `git add .` your Secret Key!
  * **Hardcoded URL inside scripts:** `$SupabaseUrl` is stored in the script; keep repository private or move `$SupabaseUrl` to `.env` if publishing open-source.
  * **Dual Gate Dependency:** Unlocking via `unlock-app.ps1` only clears the remote DB flag; if `LicenseService.trialExpiryDate` has passed, builds still stay locked offline until expiry is extended or removed.

---

🔄 **Loop Complete — Back to Start:** [00. Service Index](./00_INDEX.md) | [03. License Service](./03_license_service.md)
