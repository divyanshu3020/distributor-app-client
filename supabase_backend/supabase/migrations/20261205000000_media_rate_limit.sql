-- Migration: 20261205000000_media_rate_limit.sql
-- Description: Tracks per-user presign requests for server-side media upload rate limiting.

CREATE TABLE IF NOT EXISTS public.media_upload_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    product_id TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_media_upload_requests_user_time
    ON public.media_upload_requests(user_id, created_at DESC);

ALTER TABLE public.media_upload_requests ENABLE ROW LEVEL SECURITY;
-- Strictly server-managed via Edge Function service_role; no public/client policies needed.
