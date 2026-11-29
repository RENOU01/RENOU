-- RENOU: no limitar la precisión decimal de las coordenadas GPS.
-- Las vistas dependientes se recrean dentro de la misma transacción, conservando
-- las columnas públicas y los permisos, sin exponer la vista interna AUDIP.
begin;

drop view public.avistamientos_audip;
drop view public.avistamientos_publicos;

alter table public.avistamientos
  alter column lat type numeric using lat::numeric,
  alter column lon type numeric using lon::numeric,
  alter column "C5la" type numeric using "C5la"::numeric,
  alter column "C5lo" type numeric using "C5lo"::numeric;

comment on column public.avistamientos.lat is
  'Latitud GPS del avistamiento. NUMERIC sin escala fija; no redondear ni truncar.';
comment on column public.avistamientos.lon is
  'Longitud GPS del avistamiento. NUMERIC sin escala fija; no redondear ni truncar.';
comment on column public.avistamientos."C5la" is
  'Latitud GPS reportada por el usuario. NUMERIC sin escala fija; no redondear ni truncar.';
comment on column public.avistamientos."C5lo" is
  'Longitud GPS reportada por el usuario. NUMERIC sin escala fija; no redondear ni truncar.';

create view public.avistamientos_publicos
with (security_invoker = true)
as
select
  id, created_at, tipo, estado, ce, ie, resultado,
  "C1", "C2", "C3", "C4p", "C4d", "C4c", "C4dir",
  lat, lon, "D1", "D2", "D3", "D4", "D5", "D5d",
  "E1", "E2", "E3", "F1", "F2", "F3",
  media_urls, descripcion, extra, "J1", anonimo, publicado, video_link
from public.avistamientos
where publicado = true;

grant select (
  id, created_at, tipo, estado, ce, ie, resultado,
  "C1", "C2", "C3", "C4p", "C4d", "C4c", "C4dir",
  lat, lon, "D1", "D2", "D3", "D4", "D5", "D5d",
  "E1", "E2", "E3", "F1", "F2", "F3",
  media_urls, descripcion, extra, "J1", anonimo, publicado, video_link
) on public.avistamientos to anon, authenticated;

create view public.avistamientos_audip
with (security_invoker = true)
as
select
  id, created_at, tipo, estado, ce, ie, resultado,
  "A1", "A2", nombre, email, telefono, "B4",
  "C1", "C2", "C3", "C4p", "C4d", "C4c", "C4dir",
  "C5la", "C5lo", lat, lon,
  "D1", "D2", "D3", "D4", "D5", "D5d",
  "E1", "E2", "E3", "F1", "F2", "F3",
  media_urls, descripcion, extra, "I1", "I2", "I3", "I4", "J1",
  anonimo, investigador, observaciones_internas, publicado,
  revisado_por, revisado_en, meta_ip, meta_ciudad_ip, meta_pais_ip,
  meta_navegador, meta_so, meta_dispositivo, meta_user_agent,
  meta_idioma, meta_pantalla, meta_zona_horaria
from public.avistamientos
order by created_at desc;

revoke all on public.avistamientos_audip from public, anon, authenticated;

commit;
