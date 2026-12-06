# Bhagwati Plastics — Linked-List Service Architecture Map

> Read from top to bottom like a **linked list** (Lego blocks from app boot $\rightarrow$ auth $\rightarrow$ catalog $\rightarrow$ cart $\rightarrow$ quotes $\rightarrow$ dispatch $\rightarrow$ ops).  
> **Security Note:** This folder contains **variable names only** — zero live keys, tokens, or secrets are stored here.

---

### Full Service Chain (23 Nodes)

| # | Service MD | Source File | Security Score |
| :--- | :--- | :--- | :--- |
| 01 | [Env Config](./01_env_config.md) | `flutter_client/lib/core/config/env.dart` | **6 / 10** |
| 02 | [Supabase Service](./02_supabase_service.md) | `flutter_client/lib/core/services/supabase_service.dart` | **7 / 10** |
| 03 | [License Service](./03_license_service.md) | `flutter_client/lib/core/services/license_service.dart` | **5 / 10** |
| 04 | [Auth Service](./04_auth_service.md) | `flutter_client/lib/features/auth_rbac/services/auth_service.dart` | **4 / 10** *(Demo Mode Active)* |
| 05 | [Inventory Service](./05_inventory_service.md) | `flutter_client/lib/features/inventory/services/inventory_service.dart` | **7 / 10** |
| 06 | [Media Upload Service](./06_media_upload_service.md) | `flutter_client/lib/core/services/media_upload_service.dart` | **9 / 10** |
| 07 | [Edge Fn: R2 Media Signer](./07_r2_media_signer_fn.md) | `supabase_backend/supabase/functions/r2-media-signer/index.ts` | **9 / 10** |
| 08 | [Pricing Calculator](./08_pricing_calculator.md) | `flutter_client/lib/core/utils/pricing_calculator.dart` | **7 / 10** |
| 09 | [Currency Formatter](./09_currency_formatter.md) | `flutter_client/lib/core/utils/currency_formatter.dart` | **9 / 10** |
| 10 | [Date Formatter](./10_date_formatter.md) | `flutter_client/lib/core/utils/date_formatter.dart` | **9 / 10** |
| 11 | [Cart Service](./11_cart_service.md) | `flutter_client/lib/features/ordering_vehicles/services/cart_service.dart` | **5 / 10** |
| 12 | [Edge Fn: Calculate Vehicle Fare](./12_calculate_vehicle_fare_fn.md) | `supabase_backend/supabase/functions/calculate-vehicle-fare/index.ts` | **5 / 10** |
| 13 | [Quote Service](./13_quote_service.md) | `flutter_client/lib/features/quotes/services/quote_service.dart` | **6 / 10** |
| 14 | [Edge Fn: Generate Quote PDF](./14_generate_quote_pdf_fn.md) | `supabase_backend/supabase/functions/generate-quote-pdf/index.ts` | **7 / 10** |
| 15 | [Dispatch Service](./15_dispatch_service.md) | `flutter_client/lib/features/dispatch_otp/services/dispatch_service.dart` | **7 / 10** |
| 16 | [Edge Fn: Send Delivery OTP](./16_send_delivery_otp_fn.md) | `supabase_backend/supabase/functions/send-delivery-otp/index.ts` | **8 / 10** |
| 17 | [Edge Fn: Verify Delivery OTP](./17_verify_delivery_otp_fn.md) | `supabase_backend/supabase/functions/verify-delivery-otp/index.ts` | **7 / 10** |
| 18 | [Announcement Service](./18_announcement_service.md) | `flutter_client/lib/features/announcements/services/announcement_service.dart` | **6 / 10** |
| 19 | [Notification Service](./19_notification_service.md) | `flutter_client/lib/features/notifications/services/notification_service.dart` | **7 / 10** |
| 20 | [Edge Fn: Push Notifications](./20_push_notifications_fn.md) | `supabase_backend/supabase/functions/push-notifications/index.ts` | **4 / 10** |
| 21 | [Analytics Service](./21_analytics_service.md) | `flutter_client/lib/features/analytics/services/analytics_service.dart` | **7 / 10** |
| 22 | [Kill-Switch Ops Scripts](./22_kill_switch_scripts.md) | `scripts/lock-app.ps1`, `scripts/unlock-app.ps1` | **8 / 10** |
| 23 | [Error Mapper](./23_error_mapper.md) | `flutter_client/lib/core/utils/error_mapper.dart` | **9 / 10** |

---

➡️ **Start Tour:** [01_env_config.md](./01_env_config.md)
