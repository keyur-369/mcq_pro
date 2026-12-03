-- ============================================================================
-- Migration: Add scheduled_at column to public.tests
-- Allows teachers to schedule a test for a future date & time or reschedule it.
-- NULL means the test is available immediately (instant).
-- ============================================================================

ALTER TABLE public.tests
ADD COLUMN IF NOT EXISTS scheduled_at TIMESTAMPTZ DEFAULT NULL;
