-- Migration: 20261206000001_profile_avatar_url.sql
-- Description: Adds optional avatar_url column to public.profiles for distributor & user profile photos.

ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS avatar_url TEXT;
