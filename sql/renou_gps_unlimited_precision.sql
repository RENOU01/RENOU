-- RENOU: no limitar la precisión decimal de las coordenadas GPS.
-- numeric(9,6) fuerza escala de seis decimales; numeric sin typmod conserva
-- todos los decimales que entregue el GPS y que PostgreSQL pueda almacenar.
begin;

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

commit;
