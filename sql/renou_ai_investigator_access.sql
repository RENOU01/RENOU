-- RENOU: restringir perfiles completos de investigadores a administradores activos.
-- La web pública y los listados de asignación usan una proyección sin teléfono ni flags internos.
begin;

create or replace view public.investigadores_publicos as
select nombre, rol, grupo, email_contacto, foto_url, orden, activo
from public.investigadores
where activo is true;

grant select on table public.investigadores_publicos to anon, authenticated;
revoke insert, update, delete, truncate, references, trigger on table public.investigadores_publicos from anon, authenticated;

drop policy if exists "Investigadores leen perfiles" on public.investigadores;
drop policy if exists "Administradores activos leen todos los perfiles" on public.investigadores;
create policy "Administradores activos leen todos los perfiles"
on public.investigadores
for select
to authenticated
using (public.renou_ai_is_admin());

commit;
