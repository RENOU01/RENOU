-- RENOU: las proyecciones públicas aplican RLS del usuario que consulta.
-- Se conceden solo las columnas ya expuestas por cada vista.
begin;

grant select (
  id, created_at, tipo, estado, ce, ie, resultado,
  "C1", "C2", "C3", "C4p", "C4d", "C4c", "C4dir",
  lat, lon, "D1", "D2", "D3", "D4", "D5", "D5d",
  "E1", "E2", "E3", "F1", "F2", "F3",
  media_urls, descripcion, extra, "J1", anonimo, publicado, video_link
) on public.avistamientos to anon, authenticated;

drop policy if exists "Público lee casos publicados" on public.avistamientos;
create policy "Público lee casos publicados"
on public.avistamientos for select to anon
using (publicado is true);

drop policy if exists "Usuarios autenticados leen casos publicados" on public.avistamientos;
create policy "Usuarios autenticados leen casos publicados"
on public.avistamientos for select to authenticated
using (publicado is true);

alter view public.avistamientos_publicos set (security_invoker = true);

grant select (nombre, rol, grupo, email_contacto, foto_url, orden, activo)
on public.investigadores to anon, authenticated;

drop policy if exists "Público ve investigadores activos" on public.investigadores;
create policy "Público ve investigadores activos"
on public.investigadores for select to anon
using (activo is true);

drop policy if exists "Usuarios ven investigadores activos públicos" on public.investigadores;
create policy "Usuarios ven investigadores activos públicos"
on public.investigadores for select to authenticated
using (activo is true);

alter view public.investigadores_publicos set (security_invoker = true);

commit;
