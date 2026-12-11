-- Consolidate permissive SELECT policies without broadening access.
-- Public visitors retain only published/active rows; authenticated access
-- combines the previous conditions in one policy per table.

DROP POLICY IF EXISTS "Administradores activos leen todas las agrupaciones" ON public.agrupaciones;
DROP POLICY IF EXISTS "Publico lee agrupaciones" ON public.agrupaciones;

CREATE POLICY "Publico lee agrupaciones"
ON public.agrupaciones
FOR SELECT
TO anon
USING (activa IS TRUE);

CREATE POLICY "Administradores activos leen todas las agrupaciones"
ON public.agrupaciones
FOR SELECT
TO authenticated
USING ((activa IS TRUE) OR public.renou_ai_is_admin());

DROP POLICY IF EXISTS "Investigadores activos leen casos" ON public.avistamientos;
DROP POLICY IF EXISTS "Usuarios autenticados leen casos publicados" ON public.avistamientos;
DROP POLICY IF EXISTS "Authenticated users read published cases and active investigators" ON public.avistamientos;

CREATE POLICY "Authenticated users read published cases and active investigators"
ON public.avistamientos
FOR SELECT
TO authenticated
USING (
  publicado IS TRUE
  OR EXISTS (
    SELECT 1
    FROM public.investigadores i
    WHERE i.id = (SELECT auth.uid())
      AND i.activo IS TRUE
  )
);

-- Keep the separate anonymous policy for published cases.
DROP POLICY IF EXISTS "Administradores y coordinadores leen todos los perfiles" ON public.investigadores;
DROP POLICY IF EXISTS "Investigador consulta su propio perfil" ON public.investigadores;
DROP POLICY IF EXISTS "Active investigator directory and own profile access" ON public.investigadores;

CREATE POLICY "Active investigator directory and own profile access"
ON public.investigadores
FOR SELECT
TO authenticated
USING (
  id = (SELECT auth.uid())
  OR private.renou_can_view_investigator_directory()
);
