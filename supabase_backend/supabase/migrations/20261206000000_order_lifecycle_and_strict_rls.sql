-- Migration: 20261206000000_order_lifecycle_and_strict_rls.sql
-- Description: Adds 'loading' stage to orders.status, restricts order DELETE to Super Admin,
-- and restricts direct order UPDATE to Staff/Super Admin (Distributor is Create + Read own only;
-- delivery completion is handled securely by verify-delivery-otp Edge Function via service_role).

-- 1. Update orders.status CHECK constraint to include 'loading'
DO $$
DECLARE
    v_constraint_name TEXT;
BEGIN
    SELECT c.conname INTO v_constraint_name
    FROM pg_constraint c
    JOIN pg_class t ON t.oid = c.conrelid
    JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'public'
      AND t.relname = 'orders'
      AND c.contype = 'c'
      AND pg_get_constraintdef(c.oid) LIKE '%status%in_production%';

    IF v_constraint_name IS NOT NULL THEN
        EXECUTE format('ALTER TABLE public.orders DROP CONSTRAINT %I', v_constraint_name);
    END IF;
END $$;

ALTER TABLE public.orders
    ADD CONSTRAINT orders_status_check CHECK (
        status IN (
            'pending_quote',
            'confirmed',
            'in_production',
            'packing',
            'loading',
            'dispatched',
            'out_for_delivery',
            'delivered',
            'cancelled'
        )
    );

-- 2. Strict Order RLS:
-- Distributors can ONLY READ their own orders & CREATE new orders.
-- Only Staff and Super Admin can UPDATE order status & dispatch details.
-- Only Super Admin can DELETE orders.
DROP POLICY IF EXISTS "orders_update_policy" ON public.orders;
CREATE POLICY "orders_update_policy" ON public.orders
    FOR UPDATE
    USING (public.is_staff_or_admin())
    WITH CHECK (public.is_staff_or_admin());

DROP POLICY IF EXISTS "orders_delete_policy" ON public.orders;
CREATE POLICY "orders_delete_policy" ON public.orders
    FOR DELETE
    USING (public.is_super_admin());
