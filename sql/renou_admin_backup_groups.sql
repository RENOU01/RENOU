-- RENOU: administradores activos necesitan exportar también agrupaciones inactivas.
begin;

drop policy if exists "Administradores activos leen todas las agrupaciones"
  on public.agrupaciones;

create policy "Administradores activos leen todas las agrupaciones"
on public.agrupaciones
for select
to authenticated
using (public.renou_ai_is_admin());

commit;
