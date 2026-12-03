-- ============================================================================
-- Migration: Add shuffle_questions column to public.tests
-- Controls whether MCQs and options are shuffled per student (default true).
-- ============================================================================

ALTER TABLE public.tests
ADD COLUMN IF NOT EXISTS shuffle_questions BOOLEAN NOT NULL DEFAULT true;
