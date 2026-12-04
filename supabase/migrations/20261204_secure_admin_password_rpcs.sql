-- ============================================================================
-- MCQ Pro: restrict the admin password RPCs to authenticated admins
-- Date: 2026-12-04
--
-- Problem
--   public.admin_create_teacher, public.admin_reset_teacher_password and
--   public.admin_set_user_password are SECURITY DEFINER functions that write
--   straight to auth.users.encrypted_password. They were granted to `anon`
--   (supabase/admin_teacher_auth_setup.sql) and performed no authorization
--   check of their own, so anybody holding the project's public anon key could
--   call admin_set_user_password(<any user id>, <email>, '<new password>') and
--   take over any account, administrators included.
--
-- Fix
--   1. Re-declare all three functions with an `IF NOT public.is_admin()` guard.
--      Bodies are otherwise byte-for-byte identical to the originals.
--   2. Revoke EXECUTE from PUBLIC and anon, and grant it to `authenticated`
--      only. (PostgreSQL grants EXECUTE to PUBLIC by default on CREATE
--      FUNCTION, so revoking `anon` alone would not be enough -- anon
--      inherits whatever PUBLIC holds.)
--
-- Not changed here
--   * public.repair_auth_users() stays callable by anon: SupabaseService.login()
--     invokes it after a failed sign-in, when the caller is still anonymous.
--     It only rewrites NULL token columns to '' and confirms pending emails.
--   * public.users.temporary_password still stores admin-issued passwords in
--     cleartext. Removing it means reworking the admin password vault screen
--     and is deliberately left to a separate change.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- public.admin_create_teacher
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_create_teacher(
    p_email TEXT,
    p_password TEXT,
    p_name TEXT,
    p_institution TEXT DEFAULT 'Sharda Mandir',
    p_academic_year TEXT DEFAULT '2026-2027'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
    v_user_id UUID;
    v_encrypted_pw TEXT;
    v_clean_email TEXT := LOWER(TRIM(p_email));
    v_clean_pw TEXT := TRIM(p_password);
BEGIN
    -- SECURITY GUARD (added 2026-12-04): this function is SECURITY DEFINER and
    -- writes directly to auth.users. Without this check, any caller holding the
    -- public anon key could set the password of any account, including admins.
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'admin_create_teacher: permission denied - admin role required'
            USING ERRCODE = '42501';
    END IF;

    -- Encrypt temporary password using bcrypt
    v_encrypted_pw := extensions.crypt(v_clean_pw, extensions.gen_salt('bf', 10));

    -- Check if user already exists in auth.users
    SELECT id INTO v_user_id FROM auth.users WHERE LOWER(email) = v_clean_email;

    IF v_user_id IS NULL THEN
        v_user_id := gen_random_uuid();

        -- Insert directly into auth.users with pre-confirmed email and NON-NULL empty token strings
        INSERT INTO auth.users (
            instance_id,
            id,
            aud,
            role,
            email,
            encrypted_password,
            email_confirmed_at,
            recovery_sent_at,
            last_sign_in_at,
            raw_app_meta_data,
            raw_user_meta_data,
            created_at,
            updated_at,
            confirmation_token,
            recovery_token,
            email_change_token_new,
            email_change
        ) VALUES (
            '00000000-0000-0000-0000-000000000000',
            v_user_id,
            'authenticated',
            'authenticated',
            v_clean_email,
            v_encrypted_pw,
            now(), -- Pre-confirm email so teacher can login immediately!
            now(),
            now(),
            '{"provider":"email","providers":["email"]}'::jsonb,
            json_build_object('role', 'teacher', 'name', p_name)::jsonb,
            now(),
            now(),
            '', -- Empty strings prevent GoTrue scan error on NULL!
            '',
            '',
            ''
        );

        -- Insert identity row
        BEGIN
            INSERT INTO auth.identities (
                id,
                user_id,
                identity_data,
                provider,
                provider_id,
                last_sign_in_at,
                created_at,
                updated_at
            ) VALUES (
                gen_random_uuid()::text,
                v_user_id,
                json_build_object('sub', v_user_id::text, 'email', v_clean_email)::jsonb,
                'email',
                v_clean_email,
                now(),
                now(),
                now()
            );
        EXCEPTION WHEN OTHERS THEN
            BEGIN
                INSERT INTO auth.identities (
                    id,
                    user_id,
                    identity_data,
                    provider,
                    provider_id,
                    last_sign_in_at,
                    created_at,
                    updated_at
                ) VALUES (
                    v_user_id::text,
                    v_user_id,
                    json_build_object('sub', v_user_id::text, 'email', v_clean_email)::jsonb,
                    'email',
                    v_user_id::text,
                    now(),
                    now(),
                    now()
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END;
    ELSE
        -- User already exists: UPDATE password, PRE-CONFIRM email, and ensure tokens are not NULL
        UPDATE auth.users SET
            encrypted_password = v_encrypted_pw,
            email_confirmed_at = COALESCE(email_confirmed_at, now()),
            raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb) || json_build_object('role', 'teacher', 'name', p_name)::jsonb,
            confirmation_token = COALESCE(confirmation_token, ''),
            recovery_token = COALESCE(recovery_token, ''),
            email_change_token_new = COALESCE(email_change_token_new, ''),
            email_change = COALESCE(email_change, ''),
            updated_at = now()
        WHERE id = v_user_id;

        -- Ensure identity exists
        IF NOT EXISTS (SELECT 1 FROM auth.identities WHERE user_id = v_user_id) THEN
            BEGIN
                INSERT INTO auth.identities (
                    id,
                    user_id,
                    identity_data,
                    provider,
                    provider_id,
                    last_sign_in_at,
                    created_at,
                    updated_at
                ) VALUES (
                    v_user_id::text,
                    v_user_id,
                    json_build_object('sub', v_user_id::text, 'email', v_clean_email)::jsonb,
                    'email',
                    v_clean_email,
                    now(),
                    now(),
                    now()
                );
            EXCEPTION WHEN OTHERS THEN
                NULL;
            END;
        END IF;
    END IF;

    -- Upsert public.users profile with temporary_password recorded
    INSERT INTO public.users (
        id, email, name, role, is_active, must_change_password, temporary_password, institution, academic_year
    ) VALUES (
        v_user_id, v_clean_email, p_name, 'teacher', true, true, v_clean_pw, p_institution, p_academic_year
    )
    ON CONFLICT (id) DO UPDATE SET
        role = 'teacher',
        name = EXCLUDED.name,
        email = EXCLUDED.email,
        is_active = true,
        must_change_password = true,
        temporary_password = v_clean_pw,
        institution = EXCLUDED.institution,
        academic_year = EXCLUDED.academic_year;

    RETURN v_user_id;
END;
$$;

-- ----------------------------------------------------------------------------
-- public.admin_reset_teacher_password
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_reset_teacher_password(
    p_teacher_id UUID,
    p_new_password TEXT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
    v_encrypted_pw TEXT;
    v_email TEXT;
    v_clean_pw TEXT := TRIM(p_new_password);
BEGIN
    -- SECURITY GUARD (added 2026-12-04): this function is SECURITY DEFINER and
    -- writes directly to auth.users. Without this check, any caller holding the
    -- public anon key could set the password of any account, including admins.
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'admin_reset_teacher_password: permission denied - admin role required'
            USING ERRCODE = '42501';
    END IF;

    v_encrypted_pw := extensions.crypt(v_clean_pw, extensions.gen_salt('bf', 10));

    -- Retrieve teacher email
    SELECT LOWER(email) INTO v_email FROM public.users WHERE id = p_teacher_id;

    -- Update password in auth.users AND guarantee non-null tokens
    UPDATE auth.users SET
        encrypted_password = v_encrypted_pw,
        email_confirmed_at = COALESCE(email_confirmed_at, now()),
        confirmation_token = COALESCE(confirmation_token, ''),
        recovery_token = COALESCE(recovery_token, ''),
        email_change_token_new = COALESCE(email_change_token_new, ''),
        email_change = COALESCE(email_change, ''),
        updated_at = now()
    WHERE id = p_teacher_id OR (v_email IS NOT NULL AND LOWER(email) = v_email);

    -- Ensure identity exists in auth.identities
    IF v_email IS NOT NULL AND NOT EXISTS (SELECT 1 FROM auth.identities WHERE user_id = p_teacher_id) THEN
        BEGIN
            INSERT INTO auth.identities (
                id,
                user_id,
                identity_data,
                provider,
                provider_id,
                last_sign_in_at,
                created_at,
                updated_at
            ) VALUES (
                p_teacher_id::text,
                p_teacher_id,
                json_build_object('sub', p_teacher_id::text, 'email', v_email)::jsonb,
                'email',
                v_email,
                now(),
                now(),
                now()
            );
        EXCEPTION WHEN OTHERS THEN
            NULL;
        END;
    END IF;

    -- Update must_change_password and temporary_password in public.users
    UPDATE public.users SET
        must_change_password = true,
        temporary_password = v_clean_pw,
        is_active = true
    WHERE id = p_teacher_id OR (v_email IS NOT NULL AND LOWER(email) = v_email);

    RETURN true;
END;
$$;

-- ----------------------------------------------------------------------------
-- public.admin_set_user_password
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_set_user_password(
    p_user_id UUID,
    p_email TEXT,
    p_new_password TEXT,
    p_must_change BOOLEAN DEFAULT true
)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
    v_encrypted_pw TEXT;
    v_clean_email TEXT := LOWER(TRIM(p_email));
    v_clean_pw TEXT := TRIM(p_new_password);
BEGIN
    -- SECURITY GUARD (added 2026-12-04): this function is SECURITY DEFINER and
    -- writes directly to auth.users. Without this check, any caller holding the
    -- public anon key could set the password of any account, including admins.
    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'admin_set_user_password: permission denied - admin role required'
            USING ERRCODE = '42501';
    END IF;

    v_encrypted_pw := extensions.crypt(v_clean_pw, extensions.gen_salt('bf', 10));

    -- Update auth.users by ID or email and sanitize null tokens
    UPDATE auth.users SET
        encrypted_password = v_encrypted_pw,
        email_confirmed_at = COALESCE(email_confirmed_at, now()),
        confirmation_token = COALESCE(confirmation_token, ''),
        recovery_token = COALESCE(recovery_token, ''),
        email_change_token_new = COALESCE(email_change_token_new, ''),
        email_change = COALESCE(email_change, ''),
        updated_at = now()
    WHERE id = p_user_id OR (v_clean_email IS NOT NULL AND LOWER(email) = v_clean_email);

    -- Update public.users
    UPDATE public.users SET
        temporary_password = v_clean_pw,
        must_change_password = p_must_change,
        is_active = true
    WHERE id = p_user_id OR (v_clean_email IS NOT NULL AND LOWER(email) = v_clean_email);

    RETURN true;
END;
$$;

-- ----------------------------------------------------------------------------
-- Execution privileges: authenticated callers only (the guard above then
-- narrows that to admins). PUBLIC must be revoked explicitly.
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.admin_create_teacher(TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.admin_create_teacher(TEXT, TEXT, TEXT, TEXT, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.admin_create_teacher(TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.admin_reset_teacher_password(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.admin_reset_teacher_password(UUID, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.admin_reset_teacher_password(UUID, TEXT) TO authenticated;

REVOKE ALL ON FUNCTION public.admin_set_user_password(UUID, TEXT, TEXT, BOOLEAN) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.admin_set_user_password(UUID, TEXT, TEXT, BOOLEAN) FROM anon;
GRANT EXECUTE ON FUNCTION public.admin_set_user_password(UUID, TEXT, TEXT, BOOLEAN) TO authenticated;

