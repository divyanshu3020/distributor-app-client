-- Migration: 20261203000000_staff_crud_and_media.sql
-- Description: Grant Staff Create + Read + Update (including product images/details) while keeping Delete & Price/Cap edits strictly locked to Super Admin.

-- 1. Allow Staff and Super Admin to CREATE (INSERT) products
DROP POLICY IF EXISTS "products_insert_policy" ON public.products;
CREATE POLICY "products_insert_policy" ON public.products
    FOR INSERT
    WITH CHECK (public.is_staff_or_admin());

-- 2. Keep DELETE strictly restricted to Super Admin only (Staff cannot delete)
DROP POLICY IF EXISTS "products_delete_policy" ON public.products;
CREATE POLICY "products_delete_policy" ON public.products
    FOR DELETE
    USING (public.is_super_admin());

-- 3. Update Staff update guard trigger:
-- Staff CAN update: stock_quantity, name, category, description, units_per_package, image_url, is_active
-- Staff CANNOT update: unit_price, sku, per_distributor_max_cap, global_queue_cap, low_stock_threshold, production_lead_days_per_batch
CREATE OR REPLACE FUNCTION public.guard_staff_product_updates()
RETURNS TRIGGER AS $$
DECLARE
    v_role TEXT := public.current_user_role();
BEGIN
    IF v_role = 'staff' THEN
        IF OLD.unit_price IS DISTINCT FROM NEW.unit_price THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify product prices. Only Super Admin can alter unit prices.';
        END IF;
        IF OLD.sku IS DISTINCT FROM NEW.sku THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify product SKU.';
        END IF;
        IF OLD.per_distributor_max_cap IS DISTINCT FROM NEW.per_distributor_max_cap THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify distributor order caps.';
        END IF;
        IF OLD.global_queue_cap IS DISTINCT FROM NEW.global_queue_cap THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify global queue caps.';
        END IF;
        IF OLD.low_stock_threshold IS DISTINCT FROM NEW.low_stock_threshold THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify low stock thresholds.';
        END IF;
        IF OLD.production_lead_days_per_batch IS DISTINCT FROM NEW.production_lead_days_per_batch THEN
            RAISE EXCEPTION 'Access Denied: Restricted Staff cannot modify production lead time days.';
        END IF;
    ELSIF v_role <> 'super_admin' THEN
        RAISE EXCEPTION 'Access Denied: Distributors cannot update product catalog.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
