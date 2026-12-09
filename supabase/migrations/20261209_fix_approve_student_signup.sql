-- Fix approve_student_signup_request RPC:
-- 1. auth.identities.id is UUID in Supabase (passing ::text caused an uncaught exception in the fallback block and rolled back approval)
-- 2. Sync student_enrollments.roll_no on conflict with the auth.users trigger
CREATE OR REPLACE FUNCTION public.approve_student_signup_request(p_request_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_caller_role TEXT;
  v_req RECORD;
  v_user_id UUID := gen_random_uuid();
  v_roll_no TEXT;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Authentication required.';
  END IF;

  SELECT lower(trim(role)) INTO v_caller_role
  FROM public.users
  WHERE id = v_caller;

  SELECT * INTO v_req
  FROM public.student_signup_requests
  WHERE id = p_request_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Signup request not found.';
  END IF;

  IF v_req.status <> 'pending' THEN
    RAISE EXCEPTION 'This request has already been %.', v_req.status;
  END IF;

  IF v_caller_role <> 'admin' AND NOT (v_caller = ANY(v_req.assigned_teacher_ids)) THEN
    RAISE EXCEPTION 'You are not assigned to approve this student.';
  END IF;

  IF EXISTS (SELECT 1 FROM auth.users WHERE lower(trim(email)) = lower(trim(v_req.email))) THEN
    RAISE EXCEPTION 'An account with email % already exists.', v_req.email;
  END IF;

  -- Allocate roll number
  BEGIN
    v_roll_no := public.allocate_student_roll_no(
      v_req.institution,
      v_req.academic_year,
      v_req.standard,
      v_req.division
    );
  EXCEPTION WHEN OTHERS THEN
    SELECT (COALESCE(MAX(NULLIF(regexp_replace(roll_no, '\D', '', 'g'), '')::INT), 0) + 1)::TEXT
    INTO v_roll_no
    FROM public.users
    WHERE role = 'student';
  END;

  -- Insert into auth.users with pre-confirmed email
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
    v_req.email,
    v_req.password_encrypted,
    now(),
    now(),
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object(
      'role', 'student',
      'name', v_req.name,
      'class', NULLIF(regexp_replace(v_req.standard, '\D', '', 'g'), '')::INT,
      'division', v_req.division,
      'medium', v_req.medium,
      'student_group', v_req.student_group,
      'institution', v_req.institution,
      'academic_year', v_req.academic_year
    ),
    now(),
    now(),
    '',
    '',
    '',
    ''
  );

  -- Insert identity row (handle both UUID and legacy TEXT auth.identities.id)
  BEGIN
    INSERT INTO auth.identities (
      id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
    ) VALUES (
      gen_random_uuid(),
      v_user_id,
      jsonb_build_object('sub', v_user_id::text, 'email', v_req.email),
      'email',
      v_user_id::text,
      now(), now(), now()
    );
  EXCEPTION WHEN OTHERS THEN
    BEGIN
      INSERT INTO auth.identities (
        id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at
      ) VALUES (
        gen_random_uuid()::text,
        v_user_id,
        jsonb_build_object('sub', v_user_id::text, 'email', v_req.email),
        'email',
        v_req.email,
        now(), now(), now()
      );
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END;

  -- Insert into public.users
  INSERT INTO public.users (
    id, role, email, name, class, division, medium, roll_no,
    student_group, institution, academic_year, is_active, must_change_password
  ) VALUES (
    v_user_id,
    'student',
    v_req.email,
    v_req.name,
    NULLIF(regexp_replace(v_req.standard, '\D', '', 'g'), '')::INT,
    v_req.division,
    v_req.medium,
    v_roll_no,
    v_req.student_group,
    v_req.institution,
    v_req.academic_year,
    true,
    false
  )
  ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    class = EXCLUDED.class,
    division = EXCLUDED.division,
    medium = EXCLUDED.medium,
    roll_no = EXCLUDED.roll_no,
    student_group = EXCLUDED.student_group,
    institution = EXCLUDED.institution,
    academic_year = EXCLUDED.academic_year,
    is_active = true;

  -- Insert or sync public.student_enrollments
  INSERT INTO public.student_enrollments (
    student_id, institution, academic_year, standard, division, medium, student_group, roll_no
  ) VALUES (
    v_user_id,
    v_req.institution,
    v_req.academic_year,
    v_req.standard,
    v_req.division,
    v_req.medium,
    v_req.student_group,
    v_roll_no
  )
  ON CONFLICT (student_id, academic_year) DO UPDATE SET
    institution = EXCLUDED.institution,
    standard = EXCLUDED.standard,
    division = EXCLUDED.division,
    medium = EXCLUDED.medium,
    student_group = EXCLUDED.student_group,
    roll_no = EXCLUDED.roll_no;

  UPDATE public.student_signup_requests
  SET
    status = 'approved',
    reviewed_by = v_caller,
    reviewed_at = now(),
    password_encrypted = NULL
  WHERE id = p_request_id;

  RETURN jsonb_build_object(
    'student_id', v_user_id,
    'roll_no', v_roll_no
  );
END;
$$;

REVOKE ALL ON FUNCTION public.approve_student_signup_request(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.approve_student_signup_request(UUID) TO authenticated;
