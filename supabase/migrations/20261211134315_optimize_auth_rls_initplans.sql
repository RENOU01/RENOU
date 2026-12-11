ALTER POLICY "Administradores activos editan agrupaciones"
ON public.agrupaciones
USING (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.es_admin IS TRUE AND investigadores.activo IS TRUE))
WITH CHECK (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.es_admin IS TRUE AND investigadores.activo IS TRUE));
ALTER POLICY "Administradores activos eliminan agrupaciones"
ON public.agrupaciones
USING (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.es_admin IS TRUE AND investigadores.activo IS TRUE));
ALTER POLICY "Administradores activos insertan agrupaciones"
ON public.agrupaciones
WITH CHECK (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.es_admin IS TRUE AND investigadores.activo IS TRUE));
ALTER POLICY "Coordinadores y administradores eliminan casos"
ON public.avistamientos
USING (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.activo IS TRUE AND investigadores.rol = ANY (ARRAY['Coordinador'::text,'Administrador'::text])));
ALTER POLICY "Investigadores activos leen casos"
ON public.avistamientos
USING (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.activo IS TRUE));
ALTER POLICY "Roles autorizados editan casos"
ON public.avistamientos
USING (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.activo IS TRUE AND investigadores.rol = ANY (ARRAY['Analista'::text,'Coordinador'::text,'Administrador'::text])))
WITH CHECK (EXISTS (SELECT 1 FROM public.investigadores WHERE investigadores.id = (SELECT auth.uid()) AND investigadores.activo IS TRUE AND investigadores.rol = ANY (ARRAY['Analista'::text,'Coordinador'::text,'Administrador'::text])));