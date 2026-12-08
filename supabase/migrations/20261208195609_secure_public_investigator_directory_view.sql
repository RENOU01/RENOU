-- RENOU: view de directorio público con SECURITY INVOKER.
-- Requiere grants por columna en investigadores y política anon limitada a activos.
begin;

drop view if exists public.investigadores_publicos;

grant select (nombre, rol, grupo, foto_url, orden, activo)
on public.investigadores to anon;

drop policy if exists "Publico consulta directorio básico de investigadores activos"
on public.investigadores;

create policy "Publico consulta directorio básico de investigadores activos"
on public.investigadores
for select
to anon
using (activo is true);

create view public.investigadores_publicos
with (security_invoker = true)
as
select
  nombre,
  rol,
  grupo,
  null::text as email_contacto,
  foto_url,
  orden,
  activo
from public.investigadores
where activo is true;

grant select on public.investigadores_publicos to anon, authenticated;

commit;
