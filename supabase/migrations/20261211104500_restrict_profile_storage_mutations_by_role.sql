DROP POLICY IF EXISTS "Investigadores suben fotos" ON storage.objects;
DROP POLICY IF EXISTS "Investigadores actualizan fotos" ON storage.objects;
DROP POLICY IF EXISTS "Investigadores borran fotos" ON storage.objects;

CREATE POLICY "renou_perfiles_insert_authorized_roles"
ON storage.objects FOR INSERT TO authenticated
WITH CHECK (
  bucket_id = 'renou-perfiles'
  AND (
    (name LIKE 'investigadores/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE
        AND (i.es_admin IS TRUE OR i.rol IN ('Coordinador','Administrador'))
    ))
    OR
    (name LIKE 'logos/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE AND i.es_admin IS TRUE
    ))
  )
);

CREATE POLICY "renou_perfiles_update_authorized_roles"
ON storage.objects FOR UPDATE TO authenticated
USING (
  bucket_id = 'renou-perfiles'
  AND (
    (name LIKE 'investigadores/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE
        AND (i.es_admin IS TRUE OR i.rol IN ('Coordinador','Administrador'))
    ))
    OR
    (name LIKE 'logos/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE AND i.es_admin IS TRUE
    ))
  )
)
WITH CHECK (
  bucket_id = 'renou-perfiles'
  AND (
    (name LIKE 'investigadores/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE
        AND (i.es_admin IS TRUE OR i.rol IN ('Coordinador','Administrador'))
    ))
    OR
    (name LIKE 'logos/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE AND i.es_admin IS TRUE
    ))
  )
);

CREATE POLICY "renou_perfiles_delete_authorized_roles"
ON storage.objects FOR DELETE TO authenticated
USING (
  bucket_id = 'renou-perfiles'
  AND (
    (name LIKE 'investigadores/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE
        AND (i.es_admin IS TRUE OR i.rol IN ('Coordinador','Administrador'))
    ))
    OR
    (name LIKE 'logos/%' AND EXISTS (
      SELECT 1 FROM public.investigadores i
      WHERE i.id = (SELECT auth.uid()) AND i.activo IS TRUE AND i.es_admin IS TRUE
    ))
  )
);