-- RENOU: proteger datos completos de investigadores.
-- Acceso completo solo para administradores y coordinadores activos.
-- Cada investigador activo puede consultar su propio perfil.
-- La vista pública conserva únicamente campos de presentación no sensibles.

begin;

create or replace function private.renou_can_view_investigator_directory()
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $function$
  select exists (
    select 1
    from public.investigadores i
    where i.id = (select auth.uid())
      and i.activo is true
      and (
        i.es_admin is true
        or i.rol in ('Coordinador', 'Administrador')
      )
  );
$function$;

revoke all on function private.renou_can_view_investigator_directory() from public, anon;
grant usage on schema private to authenticated;
grant execute on function private.renou_can_view_investigator_directory() to authenticated;

drop policy if exists "Administradores activos leen todos los perfiles" on public.investigadores;
drop policy if exists "Investigador lee su propio perfil" on public.investigadores;
drop policy if exists "Publico ve investigadores activos" on public.investigadores;
drop policy if exists "Público ve investigadores activos" on public.investigadores;
drop policy if exists "Usuarios ven investigadores activos públicos" on public.investigadores;

create policy "Administradores y coordinadores leen todos los perfiles"
on public.investigadores
for select
to authenticated
using (private.renou_can_view_investigator_directory());

create policy "Investigador consulta su propio perfil"
on public.investigadores
for select
to authenticated
using ((select auth.uid()) = id);

create or replace view public.investigadores_publicos
with (security_barrier = true, security_invoker = false)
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
