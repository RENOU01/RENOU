-- Minimal Supabase-like schema for isolated RENOU AI SQL migration tests.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls;

create extension if not exists pgcrypto;

create table public.investigadores (
  id uuid primary key,
  activo boolean not null default false
);

create table public.renou_ai_config (
  id integer primary key,
  enabled_public boolean not null default false,
  enabled_research boolean not null default false,
  provider text not null default 'gemini',
  model text not null default 'gemini-2.5-flash',
  system_prompt text not null default '',
  max_output_tokens integer not null default 1200,
  temperature numeric not null default 0.2,
  public_requests_per_hour integer not null default 5,
  research_requests_per_hour integer not null default 30
);

insert into public.renou_ai_config(id, enabled_public, enabled_research)
values (1, false, false);

create table public.avistamientos (
  id text primary key,
  created_at timestamptz default now(),
  tipo text,
  estado text,
  ce text,
  ie text,
  resultado text,
  "C1" date,
  "C2" time,
  "C3" text,
  "C4p" text,
  "C4d" text,
  "C4c" text,
  "C4dir" text,
  "C5la" numeric,
  "C5lo" numeric,
  lat numeric,
  lon numeric,
  "D1" text[],
  "D2" text[],
  "D3" text,
  "D4" text[],
  "D5" text,
  "D5d" text,
  "E1" text,
  "E2" text,
  "E3" text,
  "F1" text,
  "F2" text,
  "F3" text,
  "I1" boolean,
  "I2" boolean,
  "I3" boolean,
  "I4" boolean,
  "J1" text,
  anonimo boolean,
  descripcion text,
  extra text,
  video_link text,
  media_urls text[],
  publicado boolean
);

insert into public.investigadores(id, activo)
values ('00000000-0000-0000-0000-000000000001', true);

insert into public.avistamientos(
  id, created_at, tipo, estado, "C1", "C2", "C4p", "C4d", "C4c", "C4dir",
  lat, lon, descripcion, publicado, media_urls
)
select
  'RENOU-TEST-' || lpad(n::text, 6, '0'),
  now() - interval '1 minute',
  'LP', 'EI-3', current_date, time '22:15',
  'Uruguay', 'Montevideo', 'Montevideo', 'Av. 18 de Julio 1234',
  -34.900000::numeric + (n * 0.00001),
  -56.100000::numeric + (n * 0.00001),
  'Caso de prueba ' || n,
  n <= 25,
  array[]::text[]
from generate_series(1, 26) as n;
