-- Allow students to read questions and published tests assigned to their class.
-- Handles division values such as ALL, BOTH, and comma-separated lists.

CREATE OR REPLACE FUNCTION public.can_read_test_questions(p_test_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.is_admin()
        OR EXISTS (
            SELECT 1
            FROM public.tests t
            WHERE t.id = p_test_id
              AND (t.teacher_id = auth.uid() OR t.status = 'published')
        );
$$;

REVOKE ALL ON FUNCTION public.can_read_test_questions(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_read_test_questions(UUID) TO authenticated;

DROP POLICY IF EXISTS "Read questions policy" ON public.questions;
CREATE POLICY "Read questions policy"
ON public.questions FOR SELECT
TO authenticated
USING (public.can_read_test_questions(test_id));

DROP POLICY IF EXISTS "Select tests policy" ON public.tests;
CREATE POLICY "Select tests policy"
ON public.tests FOR SELECT
TO authenticated
USING (
    public.is_admin()
    OR (public.is_teacher() AND teacher_id = auth.uid())
    OR (
        status = 'published'
        AND (
            EXISTS (
                SELECT 1
                FROM public.student_enrollments se
                WHERE se.student_id = auth.uid()
                  AND regexp_replace(coalesce(se.standard::text, ''), '\D', '', 'g')
                      = regexp_replace(public.tests.class::text, '\D', '', 'g')
                  AND (
                      public.tests.division IS NULL
                      OR trim(public.tests.division) = ''
                      OR upper(trim(public.tests.division)) IN ('ALL', 'BOTH')
                      OR upper(trim(coalesce(se.division, ''))) = ANY(
                          string_to_array(replace(upper(public.tests.division), ' ', ''), ',')
                      )
                  )
            )
            OR EXISTS (
                SELECT 1
                FROM public.users u
                WHERE u.id = auth.uid()
                  AND u.role = 'student'
                  AND regexp_replace(coalesce(u.class::text, ''), '\D', '', 'g')
                      = regexp_replace(public.tests.class::text, '\D', '', 'g')
                  AND (
                      public.tests.division IS NULL
                      OR trim(public.tests.division) = ''
                      OR upper(trim(public.tests.division)) IN ('ALL', 'BOTH')
                      OR upper(trim(coalesce(u.division, ''))) = ANY(
                          string_to_array(replace(upper(public.tests.division), ' ', ''), ',')
                      )
                  )
            )
        )
    )
);
