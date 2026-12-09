-- Teacher-approved Student Signup Requests
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Table to hold pending/approved/rejected student signup requests
CREATE TABLE IF NOT EXISTS public.student_signup_requests (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  password_encrypted TEXT,
  institution TEXT NOT NULL DEFAULT 'Sharda Mandir',
  academic_year TEXT NOT NULL DEFAULT '2026-2027',
  standard TEXT NOT NULL,
  division TEXT NOT NULL,
  medium TEXT NOT NULL,
  student_group TEXT NOT NULL DEFAULT 'Biology',
  assigned_teacher_ids UUID[] NOT NULL DEFAULT '{}',
  assigned_teacher_names TEXT[] NOT NULL DEFAULT '{}',
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  reviewed_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_student_signup_requests_status
  ON public.student_signup_requests (status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_student_signup_requests_teachers
  ON public.student_signup_requests USING GIN (assigned_teacher_ids);

ALTER TABLE public.student_signup_requests ENABLE ROW LEVEL SECURITY;

-- Teachers can view requests assigned to them; Admins can view all
DROP POLICY IF EXISTS "Teachers and admins view assigned signup requests" ON public.student_signup_requests;
CREATE POLICY "Teachers and admins view assigned signup requests"
  ON public.student_signup_requests
  FOR SELECT
  TO authenticated
  USING (
    auth.uid() = ANY(assigned_teacher_ids)
    OR EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid() AND lower(trim(u.role)) = 'admin'
    )
  );

-- Enable Realtime for teacher notifications
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'student_signup_requests'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.student_signup_requests;
  END IF;
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;

-- 2. RPC: submit_student_signup_request
-- Checks assigned teachers for (institution, standard, division, medium).
-- Stores a pending request WITHOUT creating an auth.users / public.users account yet.
CREATE OR REPLACE FUNCTION public.submit_student_signup_request(
  p_email TEXT,
  p_password TEXT,
  p_name TEXT,
  p_standard TEXT,
  p_division TEXT,
  p_medium TEXT,
  p_student_group TEXT DEFAULT 'Biology',
  p_institution TEXT DEFAULT 'Sharda Mandir',
  p_academic_year TEXT DEFAULT '2026-2027'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, auth, extensions
AS $$
DECLARE
  v_clean_email TEXT := lower(trim(p_email));
  v_clean_name TEXT := trim(p_name);
  v_clean_std TEXT := regexp_replace(lower(trim(p_standard)), '\D', '', 'g');
  v_clean_div TEXT := replace(upper(trim(p_division)), 'DIV ', '');
  v_clean_med TEXT := lower(trim(p_medium));
  v_clean_inst TEXT := lower(trim(COALESCE(p_institution, 'Sharda Mandir')));
  v_clean_group TEXT := COALESCE(NULLIF(trim(p_student_group), ''), 'Biology');
  v_teacher_ids UUID[];
  v_teacher_names TEXT[];
  v_request_id UUID;
BEGIN
  IF v_clean_email = '' OR v_clean_name = '' THEN
    RAISE EXCEPTION 'Name and email are required.';
  END IF;
  IF length(COALESCE(p_password, '')) < 6 THEN
    RAISE EXCEPTION 'Password must be at least 6 characters.';
  END IF;

  -- Check if email is already registered
  IF EXISTS (SELECT 1 FROM auth.users WHERE lower(trim(email)) = v_clean_email)
     OR EXISTS (SELECT 1 FROM public.users WHERE lower(trim(email)) = v_clean_email) THEN
    RAISE EXCEPTION 'An account with this email already exists. Please log in.';
  END IF;

  -- Check if a pending request already exists for this email
  IF EXISTS (
    SELECT 1 FROM public.student_signup_requests
    WHERE lower(trim(email)) = v_clean_email AND status = 'pending'
  ) THEN
    RAISE EXCEPTION 'A signup request for this email is already pending teacher approval.';
  END IF;

  -- Find assigned active teachers matching institution, standard, division, and medium
  SELECT
    array_agg(DISTINCT u.id),
    array_agg(DISTINCT COALESCE(NULLIF(trim(u.name), ''), u.email))
  INTO v_teacher_ids, v_teacher_names
  FROM public.teacher_assignments ta
  JOIN public.users u ON u.id = ta.teacher_id
  WHERE COALESCE(u.is_active, true) = true
    AND lower(trim(u.role)) = 'teacher'
    AND lower(trim(COALESCE(ta.institution, 'Sharda Mandir'))) = v_clean_inst
    AND (
      regexp_replace(lower(trim(ta.standard)), '\D', '', 'g') = v_clean_std
      OR lower(trim(ta.standard)) = lower(trim(p_standard))
    )
    AND (
      replace(upper(trim(ta.division)), 'DIV ', '') = v_clean_div
      OR upper(trim(ta.division)) IN ('ALL', 'BOTH')
    )
    AND (
      lower(trim(ta.medium)) = v_clean_med
      OR lower(trim(ta.medium)) IN ('both', 'all')
    );

  IF v_teacher_ids IS NULL OR array_length(v_teacher_ids, 1) IS NULL THEN
    RAISE EXCEPTION 'No teacher is assigned to % Std % Div % (%). Please contact your administrator.', p_institution, p_standard, p_division, p_medium;
  END IF;

  INSERT INTO public.student_signup_requests (
    name,
    email,
    password_encrypted,
    institution,
    academic_year,
    standard,
    division,
    medium,
    student_group,
    assigned_teacher_ids,
    assigned_teacher_names,
    status
  ) VALUES (
    v_clean_name,
    v_clean_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    p_institution,
    p_academic_year,
    p_standard,
    p_division,
    p_medium,
    v_clean_group,
    v_teacher_ids,
    v_teacher_names,
    'pending'
  )
  RETURNING id INTO v_request_id;

  RETURN jsonb_build_object(
    'request_id', v_request_id,
    'assigned_teacher_names', to_jsonb(v_teacher_names)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.submit_student_signup_request(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_student_signup_request(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) TO anon, authenticated;

-- 3. RPC: approve_student_signup_request
-- Creates the student in auth.users, public.users, and student_enrollments,
-- then marks the request as approved and clears password_encrypted.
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

-- 4. RPC: reject_student_signup_request
CREATE OR REPLACE FUNCTION public.reject_student_signup_request(p_request_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_caller_role TEXT;
  v_req RECORD;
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
    RAISE EXCEPTION 'You are not assigned to reject this student.';
  END IF;

  UPDATE public.student_signup_requests
  SET
    status = 'rejected',
    reviewed_by = v_caller,
    reviewed_at = now(),
    password_encrypted = NULL
  WHERE id = p_request_id;
END;
$$;

REVOKE ALL ON FUNCTION public.reject_student_signup_request(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.reject_student_signup_request(UUID) TO authenticated;
