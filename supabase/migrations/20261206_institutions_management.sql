-- Dynamic Institutions & Classes/Divisions Configuration
CREATE TABLE IF NOT EXISTS public.institutions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  standards TEXT[] NOT NULL DEFAULT ARRAY['11', '12']::TEXT[],
  divisions TEXT[] NOT NULL DEFAULT ARRAY['A', 'B', 'C']::TEXT[],
  mediums TEXT[] NOT NULL DEFAULT ARRAY['English', 'Gujarati']::TEXT[],
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.institutions ENABLE ROW LEVEL SECURITY;

-- Anyone (including signup screen) can read active institutions
DROP POLICY IF EXISTS "Public read active institutions" ON public.institutions;
CREATE POLICY "Public read active institutions"
  ON public.institutions
  FOR SELECT
  TO anon, authenticated
  USING (is_active = true);

-- Admins can manage all institutions
DROP POLICY IF EXISTS "Admins manage institutions" ON public.institutions;
CREATE POLICY "Admins manage institutions"
  ON public.institutions
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid() AND lower(trim(u.role)) = 'admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid() AND lower(trim(u.role)) = 'admin'
    )
  );

-- Seed existing default institutions
INSERT INTO public.institutions (name, standards, divisions, mediums)
VALUES
  ('Sharda Mandir', ARRAY['11', '12']::TEXT[], ARRAY['A', 'B', 'C']::TEXT[], ARRAY['English', 'Gujarati']::TEXT[]),
  ('Tuition ACC', ARRAY['11', '12']::TEXT[], ARRAY['ACC']::TEXT[], ARRAY['English', 'Gujarati']::TEXT[])
ON CONFLICT (name) DO NOTHING;
