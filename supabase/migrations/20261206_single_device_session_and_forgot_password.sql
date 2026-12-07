-- Single-device session enforcement for students & student forgot-password RPC (resets to 123456)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Add active_session_token column to public.users
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS active_session_token TEXT;

-- Ensure Realtime broadcasts UPDATEs on public.users for instant single-device logout
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'users'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.users;
  END IF;
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;

-- 2. RPC: student_forgot_password(p_email TEXT)
-- Resets an active student's password to '123456' and sets must_change_password = true
-- so the student is prompted to create a new password on their next login.
CREATE OR REPLACE FUNCTION public.student_forgot_password(p_email TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
  v_user_id UUID;
  v_role TEXT;
  v_is_active BOOLEAN;
  v_clean_email TEXT := lower(trim(p_email));
BEGIN
  IF v_clean_email IS NULL OR v_clean_email = '' THEN
    RAISE EXCEPTION 'Please enter your email address.';
  END IF;

  SELECT id, lower(trim(role)), is_active
    INTO v_user_id, v_role, v_is_active
  FROM public.users
  WHERE lower(trim(email)) = v_clean_email
  LIMIT 1;

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'No account found with this email address.';
  END IF;

  IF v_role <> 'student' THEN
    RAISE EXCEPTION 'Only student accounts can reset password here. Please contact the administrator.';
  END IF;

  IF COALESCE(v_is_active, true) = false THEN
    RAISE EXCEPTION 'This account has been deactivated. Please contact the administrator.';
  END IF;

  UPDATE auth.users
  SET
    encrypted_password = extensions.crypt('123456', extensions.gen_salt('bf')),
    email_confirmed_at = COALESCE(email_confirmed_at, now()),
    updated_at = now()
  WHERE id = v_user_id;

  BEGIN
    UPDATE public.users
    SET
      must_change_password = true,
      temporary_password = '123456',
      active_session_token = NULL
    WHERE id = v_user_id;
  EXCEPTION WHEN undefined_column THEN
    UPDATE public.users
    SET
      must_change_password = true
    WHERE id = v_user_id;
  END;
END;
$$;

REVOKE ALL ON FUNCTION public.student_forgot_password(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.student_forgot_password(TEXT) TO anon, authenticated;
