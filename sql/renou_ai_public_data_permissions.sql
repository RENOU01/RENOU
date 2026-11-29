-- RENOU: limitar las columnas de investigadores visibles para visitantes.
-- El sitio público usa nombre, rol, grupo, email de contacto público, foto y orden.
-- Teléfono, es_admin, UUID y datos internos permanecen privados.
begin;
revoke select on table public.investigadores from anon;
grant select (nombre, rol, grupo, email_contacto, foto_url, orden, activo)
  on table public.investigadores to anon;
revoke insert, update, delete, truncate, references, trigger on table public.avistamientos_publicos from anon, authenticated;
grant select on table public.avistamientos_publicos to anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on table public.investigadores from anon, authenticated;
commit;
