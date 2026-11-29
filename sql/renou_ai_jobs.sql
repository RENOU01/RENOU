-- RENOU AI: trabajos durables para análisis histórico por lotes.
-- Preparación únicamente: NO ejecutar en producción sin revisión y autorización.
-- No depende de pgmq ni pg_cron; la invocación del worker se programa por separado.

begin;

create table if not exists public.renou_ai_jobs (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  scope text not null check (scope in ('public', 'research')),
  owner_user_id uuid null,
  access_token_hash text not null check (access_token_hash ~ '^[0-9a-f]{64}
  question text not null check (char_length(question) between 1 and 2000),
  status text not null default 'queued'
    check (status in ('queued', 'processing', 'completed', 'failed')),
  cursor_after_id text null,
  snapshot_until_id text not null,
  snapshot_created_at timestamptz not null default now(),
  cases_scanned integer not null default 0 check (cases_scanned >= 0),
  pages_processed integer not null default 0 check (pages_processed >= 0),
  batches_processed integer not null default 0 check (batches_processed >= 0),
  lease_until timestamptz null,
  lease_token uuid null,
  attempts integer not null default 0 check (attempts >= 0),
  last_error_code text null,
  running_summary text null,
  geo_cases_with_coordinates integer not null default 0 check (geo_cases_with_coordinates >= 0),
  geo_cases_without_coordinates integer not null default 0 check (geo_cases_without_coordinates >= 0),
  geo_invalid_coordinates integer not null default 0 check (geo_invalid_coordinates >= 0),
  geo_pairs_1km bigint not null default 0 check (geo_pairs_1km >= 0),
  geo_pairs_5km bigint not null default 0 check (geo_pairs_5km >= 0),
  geo_pairs_10km bigint not null default 0 check (geo_pairs_10km >= 0),
  geo_pairs_25km bigint not null default 0 check (geo_pairs_25km >= 0),
  geo_nearest_pair jsonb null,
  geo_close_pairs jsonb not null default '[]'::jsonb,
  final_answer text null,
  started_at timestamptz null,
  completed_at timestamptz null,
  expires_at timestamptz not null default (now() + interval '30 days'),
  constraint renou_ai_job_owner_scope check (
    (scope = 'public' and owner_user_id is null)
    or (scope = 'research' and owner_user_id is not null)
  )
);

create index if not exists renou_ai_jobs_status_lease_idx
  on public.renou_ai_jobs (status, lease_until, created_at);

create index if not exists renou_ai_jobs_expiry_idx
  on public.renou_ai_jobs (expires_at);

create table if not exists public.renou_ai_job_batches (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.renou_ai_jobs(id) on delete cascade,
  batch_number integer not null check (batch_number > 0),
  first_case_id text null,
  last_case_id text null,
  case_ids text[] not null default '{}',
  cases_count integer not null check (cases_count >= 0),
  partial_analysis text not null,
  prompt_tokens integer null check (prompt_tokens is null or prompt_tokens >= 0),
  output_tokens integer null check (output_tokens is null or output_tokens >= 0),
  total_tokens integer null check (total_tokens is null or total_tokens >= 0),
  provider_latency_ms integer null check (provider_latency_ms is null or provider_latency_ms >= 0),
  created_at timestamptz not null default now(),
  unique (job_id, batch_number)
);

create index if not exists renou_ai_job_batches_job_idx
  on public.renou_ai_job_batches (job_id, batch_number);


create table if not exists public.renou_ai_job_geo_points (
  job_id uuid not null references public.renou_ai_jobs(id) on delete cascade,
  case_id text not null,
  lat_text text null,
  lon_text text null,
  event_date text null,
  lat double precision null,
  lon double precision null,
  x double precision null,
  y double precision null,
  z double precision null,
  cell_x integer null,
  cell_y integer null,
  cell_z integer null,
  created_at timestamptz not null default now(),
  primary key (job_id, case_id)
);

create index if not exists renou_ai_job_geo_cells_idx
  on public.renou_ai_job_geo_points (job_id, cell_x, cell_y, cell_z);

alter table public.renou_ai_job_geo_points enable row level security;
revoke all on table public.renou_ai_job_geo_points from public, anon, authenticated;
grant select, insert, delete on table public.renou_ai_job_geo_points to service_role;

alter table public.renou_ai_jobs enable row level security;
alter table public.renou_ai_job_batches enable row level security;

revoke all on table public.renou_ai_jobs from public, anon, authenticated;
revoke all on table public.renou_ai_job_batches from public, anon, authenticated;
grant select, insert, update, delete on table public.renou_ai_jobs to service_role;
grant select, insert, update, delete on table public.renou_ai_job_batches to service_role;

-- Limpieza acotada de trabajos vencidos; las tablas hijas se eliminan por CASCADE.
create or replace function public.renou_ai_cleanup_expired_jobs(p_limit integer default 500)
returns integer
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_deleted integer;
begin
  if p_limit is null or p_limit < 1 or p_limit > 5000 then
    raise exception 'Límite de limpieza inválido' using errcode = '22023';
  end if;
  with expired as (
    select id
    from public.renou_ai_jobs
    where expires_at <= now()
    order by expires_at
    limit p_limit
    for update skip locked
  )
  delete from public.renou_ai_jobs j
  using expired e
  where j.id = e.id;
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$function$;

revoke all on function public.renou_ai_cleanup_expired_jobs(integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_cleanup_expired_jobs(integer)
  to service_role;

-- Reclamo atómico: dos workers no pueden apropiarse simultáneamente del mismo trabajo.
-- SECURITY INVOKER y EXECUTE solo para service_role; no abre un endpoint público.
drop function if exists public.renou_ai_claim_job(uuid, text, integer);
create or replace function public.renou_ai_claim_job(
  p_job_id uuid,
  p_lease_seconds integer default 90
)
returns setof public.renou_ai_jobs
language sql
volatile
security invoker
set search_path = public, pg_temp
as $function$
  update public.renou_ai_jobs
     set status = 'processing',
         lease_until = now() + make_interval(secs => greatest(30, least(p_lease_seconds, 300))),
         lease_token = gen_random_uuid(),
         attempts = attempts + 1,
         started_at = coalesce(started_at, now()),
         updated_at = now()
   where id = p_job_id
     and expires_at > now()
     and (
       status = 'queued'
       or (status = 'processing' and lease_until < now())
     )
  returning *;
$function$;

revoke all on function public.renou_ai_claim_job(uuid, integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_claim_job(uuid, integer)
  to service_role;



-- Agrega las coordenadas de cada página al estado geoespacial del trabajo.
-- La clave (job_id, case_id) hace la operación idempotente si se reintenta un lote.

drop function if exists public.renou_ai_add_geo_points(uuid, jsonb);
create or replace function public.renou_ai_add_geo_points(
  p_job_id uuid,
  p_lease_token uuid,
  p_points jsonb
)
returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_job public.renou_ai_jobs%rowtype;
  v_point jsonb;
  v_prev record;
  v_case_id text;
  v_lat_text text;
  v_lon_text text;
  v_date text;
  v_lat double precision;
  v_lon double precision;
  v_x double precision;
  v_y double precision;
  v_z double precision;
  v_cx integer;
  v_cy integer;
  v_cz integer;
  v_h double precision;
  v_distance double precision;
  v_pairs_1 bigint := 0;
  v_pairs_5 bigint := 0;
  v_pairs_10 bigint := 0;
  v_pairs_25 bigint := 0;
  v_with_coords integer := 0;
  v_without_coords integer := 0;
  v_invalid integer := 0;
  v_nearest jsonb;
  v_close jsonb;
  v_pair jsonb;
begin
  if p_points is null or jsonb_typeof(p_points) <> 'array' then
    raise exception 'Lista de coordenadas inválida' using errcode = '22023';
  end if;
  if jsonb_array_length(p_points) > 50 then
    raise exception 'La página supera el máximo de 50 coordenadas' using errcode = '22023';
  end if;

  select * into v_job from public.renou_ai_jobs
  where id = p_job_id for update;

  if not found or v_job.status <> 'processing' or v_job.lease_until is null or v_job.lease_until <= now() or v_job.lease_token is distinct from p_lease_token then
    raise exception 'Trabajo no reclamado, lease vencido o token obsoleto' using errcode = '40001';
  end if;

  v_nearest := v_job.geo_nearest_pair;
  v_close := coalesce(v_job.geo_close_pairs, '[]'::jsonb);

  for v_point in select value from jsonb_array_elements(p_points)
  loop
    v_case_id := nullif(v_point->>'id', '');
    if v_case_id is null then
      raise exception 'Expediente sin identificador' using errcode = '22023';
    end if;
    if exists (select 1 from public.renou_ai_job_geo_points where job_id=p_job_id and case_id=v_case_id) then
      continue;
    end if;

    v_lat_text := nullif(btrim(v_point->>'latitud'), '');
    v_lon_text := nullif(btrim(v_point->>'longitud'), '');
    v_date := nullif(v_point->>'fecha', '');

    if v_lat_text is null or v_lon_text is null then
      v_without_coords := v_without_coords + 1;
      if v_lat_text is not null or v_lon_text is not null then v_invalid := v_invalid + 1; end if;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    if v_lat_text !~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$'
       or v_lon_text !~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' then
      v_without_coords := v_without_coords + 1;
      v_invalid := v_invalid + 1;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    v_lat := v_lat_text::double precision;
    v_lon := v_lon_text::double precision;
    if v_lat < -90 or v_lat > 90 or v_lon < -180 or v_lon > 180 then
      v_without_coords := v_without_coords + 1;
      v_invalid := v_invalid + 1;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    v_with_coords := v_with_coords + 1;
    v_x := 6371.0088 * cos(radians(v_lat)) * cos(radians(v_lon));
    v_y := 6371.0088 * cos(radians(v_lat)) * sin(radians(v_lon));
    v_z := 6371.0088 * sin(radians(v_lat));
    v_cx := floor(v_x / 25)::integer;
    v_cy := floor(v_y / 25)::integer;
    v_cz := floor(v_z / 25)::integer;

    for v_prev in
      select * from public.renou_ai_job_geo_points
      where job_id=p_job_id
        and cell_x between v_cx-1 and v_cx+1
        and cell_y between v_cy-1 and v_cy+1
        and cell_z between v_cz-1 and v_cz+1
    loop
      v_h := power(sin(radians(v_prev.lat-v_lat)/2),2)
        + cos(radians(v_lat))*cos(radians(v_prev.lat))*power(sin(radians(v_prev.lon-v_lon)/2),2);
      v_distance := 2 * 6371.0088 * asin(sqrt(least(1, greatest(0, v_h))));
      if v_distance > 25 then continue; end if;

      v_pairs_25 := v_pairs_25 + 1;
      if v_distance <= 10 then v_pairs_10 := v_pairs_10 + 1; end if;
      if v_distance <= 5 then v_pairs_5 := v_pairs_5 + 1; end if;
      if v_distance <= 1 then v_pairs_1 := v_pairs_1 + 1; end if;

      v_pair := jsonb_build_object(
        'caso_a', v_prev.case_id,
        'caso_b', v_case_id,
        'fecha_a', v_prev.event_date,
        'fecha_b', v_date,
        'distancia_km', v_distance
      );
      if v_nearest is null or v_distance < (v_nearest->>'distancia_km')::double precision then
        v_nearest := v_pair;
      end if;
      if v_distance <= 5 then
        v_close := v_close || jsonb_build_array(v_pair);
        select coalesce(jsonb_agg(value order by (value->>'distancia_km')::double precision), '[]'::jsonb)
          into v_close
        from (
          select value from jsonb_array_elements(v_close)
          order by (value->>'distancia_km')::double precision
          limit 12
        ) closest;
      end if;
    end loop;

    insert into public.renou_ai_job_geo_points(
      job_id,case_id,lat_text,lon_text,event_date,lat,lon,x,y,z,cell_x,cell_y,cell_z
    ) values (
      p_job_id,v_case_id,v_lat_text,v_lon_text,v_date,v_lat,v_lon,v_x,v_y,v_z,v_cx,v_cy,v_cz
    ) on conflict (job_id,case_id) do nothing;
  end loop;

  update public.renou_ai_jobs
  set geo_cases_with_coordinates = geo_cases_with_coordinates + v_with_coords,
      geo_cases_without_coordinates = geo_cases_without_coordinates + v_without_coords,
      geo_invalid_coordinates = geo_invalid_coordinates + v_invalid,
      geo_pairs_1km = geo_pairs_1km + v_pairs_1,
      geo_pairs_5km = geo_pairs_5km + v_pairs_5,
      geo_pairs_10km = geo_pairs_10km + v_pairs_10,
      geo_pairs_25km = geo_pairs_25km + v_pairs_25,
      geo_nearest_pair = v_nearest,
      geo_close_pairs = v_close,
      updated_at = now()
  where id = p_job_id;

  return jsonb_build_object(
    'total_casos_con_coordenadas', v_job.geo_cases_with_coordinates + v_with_coords,
    'total_casos_sin_coordenadas', v_job.geo_cases_without_coordinates + v_without_coords,
    'coordenadas_presentes_pero_invalidas', v_job.geo_invalid_coordinates + v_invalid,
    'pares_a_menos_de_1_km', v_job.geo_pairs_1km + v_pairs_1,
    'pares_a_menos_de_5_km', v_job.geo_pairs_5km + v_pairs_5,
    'pares_a_menos_de_10_km', v_job.geo_pairs_10km + v_pairs_10,
    'pares_a_menos_de_25_km', v_job.geo_pairs_25km + v_pairs_25,
    'par_mas_cercano', v_nearest,
    'ejemplos_pares_hasta_5_km', v_close,
    'nota', 'Proximidad geográfica entre ubicaciones de incidentes; no demuestra causalidad ni identifica personas.'
  );
end;
$function$;

revoke all on function public.renou_ai_add_geo_points(uuid, uuid, jsonb)
  from public, anon, authenticated;
grant execute on function public.renou_ai_add_geo_points(uuid, uuid, jsonb)
  to service_role;

-- Guarda una página analizada y avanza el cursor en una sola transacción.
-- Impide perder páginas si un worker falla entre la escritura del lote y el avance.
drop function if exists public.renou_ai_commit_batch(uuid, text, text, boolean, text[], text, integer, integer, integer, integer);
create or replace function public.renou_ai_commit_batch(
  p_job_id uuid,
  p_lease_token uuid,
  p_expected_cursor text,
  p_next_cursor text,
  p_has_more boolean,
  p_case_ids text[],
  p_summary text,
  p_prompt_tokens integer default null,
  p_output_tokens integer default null,
  p_total_tokens integer default null,
  p_provider_latency_ms integer default null
)
returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_job public.renou_ai_jobs%rowtype;
  v_batch_number integer;
  v_count integer;
begin
  if p_case_ids is null or cardinality(p_case_ids) < 1 or cardinality(p_case_ids) > 50 then
    raise exception 'Lote de expedientes inválido' using errcode = '22023';
  end if;
  if p_summary is null or length(btrim(p_summary)) < 1 or length(p_summary) > 12000 then
    raise exception 'Síntesis fuera de rango' using errcode = '22023';
  end if;
  if p_has_more and (p_next_cursor is null or length(p_next_cursor) < 1) then
    raise exception 'Falta el cursor de continuación' using errcode = '22023';
  end if;
  if p_prompt_tokens < 0 or p_output_tokens < 0 or p_total_tokens < 0 or p_provider_latency_ms < 0 then
    raise exception 'Métricas inválidas' using errcode = '22023';
  end if;

  select * into v_job
  from public.renou_ai_jobs
  where id = p_job_id
  for update;

  if not found or v_job.status <> 'processing' or v_job.lease_until is null or v_job.lease_until <= now() or v_job.lease_token is distinct from p_lease_token then
    raise exception 'Trabajo no reclamado, lease vencido o token obsoleto' using errcode = '40001';
  end if;
  if v_job.cursor_after_id is distinct from p_expected_cursor then
    raise exception 'El cursor del trabajo cambió; no se confirma el lote' using errcode = '40001';
  end if;

  v_batch_number := v_job.batches_processed + 1;

  insert into public.renou_ai_job_batches(
    job_id, batch_number, first_case_id, last_case_id, case_ids,
    cases_count, partial_analysis, prompt_tokens, output_tokens,
    total_tokens, provider_latency_ms
  ) values (
    p_job_id, v_batch_number, p_case_ids[1], p_case_ids[cardinality(p_case_ids)],
    p_case_ids, cardinality(p_case_ids), left(btrim(p_summary), 4000),
    p_prompt_tokens, p_output_tokens, p_total_tokens, p_provider_latency_ms
  );

  update public.renou_ai_jobs
  set cursor_after_id = p_next_cursor,
      cases_scanned = cases_scanned + cardinality(p_case_ids),
      pages_processed = pages_processed + 1,
      batches_processed = batches_processed + 1,
      running_summary = btrim(p_summary),
      final_answer = case when p_has_more then null else btrim(p_summary) end,
      status = case when p_has_more then 'queued' else 'completed' end,
      lease_until = null,
      completed_at = case when p_has_more then null else now() end,
      updated_at = now(),
      last_error_code = null
  where id = p_job_id;

  return jsonb_build_object(
    'committed', true,
    'batch_number', v_batch_number,
    'cases_scanned', v_job.cases_scanned + cardinality(p_case_ids),
    'status', case when p_has_more then 'queued' else 'completed' end
  );
end;
$function$;

revoke all on function public.renou_ai_commit_batch(uuid, uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_commit_batch(uuid, uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
  to service_role;

commit;

-- Política de operación:
-- 1. La API crea el trabajo con un token aleatorio; solo almacena SHA-256(token) y fija snapshot_until_id al ID máximo existente.
-- 2. Cada ejecución del worker reclama el trabajo con renou_ai_claim_job.
-- 3. Lee una página de casos, analiza ese lote y guarda IDs + síntesis parcial.
-- 4. Actualiza cursor/contadores y libera lease para la siguiente ejecución.
-- 5. Solo marca completed cuando no hay más páginas y la síntesis final fue guardada.
-- 6. Los errores transitorios liberan el lease; los permanentes marcan failed.
-- 7. La limpieza de trabajos vencidos debe programarse aparte.
),
  question text not null check (char_length(question) between 1 and 2000),
  status text not null default 'queued'
    check (status in ('queued', 'processing', 'completed', 'failed')),
  cursor_after_id text null,
  snapshot_until_id text null,
  snapshot_created_at timestamptz not null default now(),
  cases_scanned integer not null default 0 check (cases_scanned >= 0),
  pages_processed integer not null default 0 check (pages_processed >= 0),
  batches_processed integer not null default 0 check (batches_processed >= 0),
  lease_until timestamptz null,
  lease_token uuid null,
  attempts integer not null default 0 check (attempts >= 0),
  last_error_code text null,
  running_summary text null,
  geo_cases_with_coordinates integer not null default 0 check (geo_cases_with_coordinates >= 0),
  geo_cases_without_coordinates integer not null default 0 check (geo_cases_without_coordinates >= 0),
  geo_invalid_coordinates integer not null default 0 check (geo_invalid_coordinates >= 0),
  geo_pairs_1km bigint not null default 0 check (geo_pairs_1km >= 0),
  geo_pairs_5km bigint not null default 0 check (geo_pairs_5km >= 0),
  geo_pairs_10km bigint not null default 0 check (geo_pairs_10km >= 0),
  geo_pairs_25km bigint not null default 0 check (geo_pairs_25km >= 0),
  geo_nearest_pair jsonb null,
  geo_close_pairs jsonb not null default '[]'::jsonb,
  final_answer text null,
  started_at timestamptz null,
  completed_at timestamptz null,
  expires_at timestamptz not null default (now() + interval '7 days'),
  constraint renou_ai_job_owner_scope check (
    (scope = 'public' and owner_user_id is null)
    or (scope = 'research' and owner_user_id is not null)
  )
);

create index if not exists renou_ai_jobs_status_lease_idx
  on public.renou_ai_jobs (status, lease_until, created_at);

create index if not exists renou_ai_jobs_expiry_idx
  on public.renou_ai_jobs (expires_at);

create table if not exists public.renou_ai_job_batches (
  id uuid primary key default gen_random_uuid(),
  job_id uuid not null references public.renou_ai_jobs(id) on delete cascade,
  batch_number integer not null check (batch_number > 0),
  first_case_id text null,
  last_case_id text null,
  case_ids text[] not null default '{}',
  cases_count integer not null check (cases_count >= 0),
  partial_analysis text not null,
  prompt_tokens integer null check (prompt_tokens is null or prompt_tokens >= 0),
  output_tokens integer null check (output_tokens is null or output_tokens >= 0),
  total_tokens integer null check (total_tokens is null or total_tokens >= 0),
  provider_latency_ms integer null check (provider_latency_ms is null or provider_latency_ms >= 0),
  created_at timestamptz not null default now(),
  unique (job_id, batch_number)
);

create index if not exists renou_ai_job_batches_job_idx
  on public.renou_ai_job_batches (job_id, batch_number);


create table if not exists public.renou_ai_job_geo_points (
  job_id uuid not null references public.renou_ai_jobs(id) on delete cascade,
  case_id text not null,
  lat_text text null,
  lon_text text null,
  event_date text null,
  lat double precision null,
  lon double precision null,
  x double precision null,
  y double precision null,
  z double precision null,
  cell_x integer null,
  cell_y integer null,
  cell_z integer null,
  created_at timestamptz not null default now(),
  primary key (job_id, case_id)
);

create index if not exists renou_ai_job_geo_cells_idx
  on public.renou_ai_job_geo_points (job_id, cell_x, cell_y, cell_z);

alter table public.renou_ai_job_geo_points enable row level security;
revoke all on table public.renou_ai_job_geo_points from public, anon, authenticated;
grant select, insert, delete on table public.renou_ai_job_geo_points to service_role;

alter table public.renou_ai_jobs enable row level security;
alter table public.renou_ai_job_batches enable row level security;

revoke all on table public.renou_ai_jobs from public, anon, authenticated;
revoke all on table public.renou_ai_job_batches from public, anon, authenticated;
grant select, insert, update, delete on table public.renou_ai_jobs to service_role;
grant select, insert, update, delete on table public.renou_ai_job_batches to service_role;

-- Limpieza acotada de trabajos vencidos; las tablas hijas se eliminan por CASCADE.
create or replace function public.renou_ai_cleanup_expired_jobs(p_limit integer default 500)
returns integer
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_deleted integer;
begin
  if p_limit is null or p_limit < 1 or p_limit > 5000 then
    raise exception 'Límite de limpieza inválido' using errcode = '22023';
  end if;
  with expired as (
    select id
    from public.renou_ai_jobs
    where expires_at <= now()
    order by expires_at
    limit p_limit
    for update skip locked
  )
  delete from public.renou_ai_jobs j
  using expired e
  where j.id = e.id;
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$function$;

revoke all on function public.renou_ai_cleanup_expired_jobs(integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_cleanup_expired_jobs(integer)
  to service_role;

-- Reclamo atómico: dos workers no pueden apropiarse simultáneamente del mismo trabajo.
-- SECURITY INVOKER y EXECUTE solo para service_role; no abre un endpoint público.
create or replace function public.renou_ai_claim_job(
  p_job_id uuid,
  p_lease_seconds integer default 90
)
returns setof public.renou_ai_jobs
language sql
volatile
security invoker
set search_path = public, pg_temp
as $function$
  update public.renou_ai_jobs
     set status = 'processing',
         lease_until = now() + make_interval(secs => greatest(30, least(p_lease_seconds, 300))),
         lease_token = gen_random_uuid(),
         attempts = attempts + 1,
         started_at = coalesce(started_at, now()),
         updated_at = now()
   where id = p_job_id
     and expires_at > now()
     and (
       status = 'queued'
       or (status = 'processing' and lease_until < now())
     )
  returning *;
$function$;

revoke all on function public.renou_ai_claim_job(uuid, integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_claim_job(uuid, integer)
  to service_role;



-- Agrega las coordenadas de cada página al estado geoespacial del trabajo.
-- La clave (job_id, case_id) hace la operación idempotente si se reintenta un lote.

drop function if exists public.renou_ai_add_geo_points(uuid, jsonb);
create or replace function public.renou_ai_add_geo_points(
  p_job_id uuid,
  p_lease_token uuid,
  p_points jsonb
)
returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_job public.renou_ai_jobs%rowtype;
  v_point jsonb;
  v_prev record;
  v_case_id text;
  v_lat_text text;
  v_lon_text text;
  v_date text;
  v_lat double precision;
  v_lon double precision;
  v_x double precision;
  v_y double precision;
  v_z double precision;
  v_cx integer;
  v_cy integer;
  v_cz integer;
  v_h double precision;
  v_distance double precision;
  v_pairs_1 bigint := 0;
  v_pairs_5 bigint := 0;
  v_pairs_10 bigint := 0;
  v_pairs_25 bigint := 0;
  v_with_coords integer := 0;
  v_without_coords integer := 0;
  v_invalid integer := 0;
  v_nearest jsonb;
  v_close jsonb;
  v_pair jsonb;
begin
  if p_points is null or jsonb_typeof(p_points) <> 'array' then
    raise exception 'Lista de coordenadas inválida' using errcode = '22023';
  end if;
  if jsonb_array_length(p_points) > 50 then
    raise exception 'La página supera el máximo de 50 coordenadas' using errcode = '22023';
  end if;

  select * into v_job from public.renou_ai_jobs
  where id = p_job_id for update;

  if not found or v_job.status <> 'processing' or v_job.lease_until is null or v_job.lease_until <= now() or v_job.lease_token is distinct from p_lease_token then
    raise exception 'Trabajo no reclamado, lease vencido o token obsoleto' using errcode = '40001';
  end if;

  v_nearest := v_job.geo_nearest_pair;
  v_close := coalesce(v_job.geo_close_pairs, '[]'::jsonb);

  for v_point in select value from jsonb_array_elements(p_points)
  loop
    v_case_id := nullif(v_point->>'id', '');
    if v_case_id is null then
      raise exception 'Expediente sin identificador' using errcode = '22023';
    end if;
    if exists (select 1 from public.renou_ai_job_geo_points where job_id=p_job_id and case_id=v_case_id) then
      continue;
    end if;

    v_lat_text := nullif(btrim(v_point->>'latitud'), '');
    v_lon_text := nullif(btrim(v_point->>'longitud'), '');
    v_date := nullif(v_point->>'fecha', '');

    if v_lat_text is null or v_lon_text is null then
      v_without_coords := v_without_coords + 1;
      if v_lat_text is not null or v_lon_text is not null then v_invalid := v_invalid + 1; end if;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    if v_lat_text !~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$'
       or v_lon_text !~ '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)$' then
      v_without_coords := v_without_coords + 1;
      v_invalid := v_invalid + 1;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    v_lat := v_lat_text::double precision;
    v_lon := v_lon_text::double precision;
    if v_lat < -90 or v_lat > 90 or v_lon < -180 or v_lon > 180 then
      v_without_coords := v_without_coords + 1;
      v_invalid := v_invalid + 1;
      insert into public.renou_ai_job_geo_points(job_id,case_id,lat_text,lon_text,event_date)
      values (p_job_id,v_case_id,v_lat_text,v_lon_text,v_date)
      on conflict (job_id,case_id) do nothing;
      continue;
    end if;

    v_with_coords := v_with_coords + 1;
    v_x := 6371.0088 * cos(radians(v_lat)) * cos(radians(v_lon));
    v_y := 6371.0088 * cos(radians(v_lat)) * sin(radians(v_lon));
    v_z := 6371.0088 * sin(radians(v_lat));
    v_cx := floor(v_x / 25)::integer;
    v_cy := floor(v_y / 25)::integer;
    v_cz := floor(v_z / 25)::integer;

    for v_prev in
      select * from public.renou_ai_job_geo_points
      where job_id=p_job_id
        and cell_x between v_cx-1 and v_cx+1
        and cell_y between v_cy-1 and v_cy+1
        and cell_z between v_cz-1 and v_cz+1
    loop
      v_h := power(sin(radians(v_prev.lat-v_lat)/2),2)
        + cos(radians(v_lat))*cos(radians(v_prev.lat))*power(sin(radians(v_prev.lon-v_lon)/2),2);
      v_distance := 2 * 6371.0088 * asin(sqrt(least(1, greatest(0, v_h))));
      if v_distance > 25 then continue; end if;

      v_pairs_25 := v_pairs_25 + 1;
      if v_distance <= 10 then v_pairs_10 := v_pairs_10 + 1; end if;
      if v_distance <= 5 then v_pairs_5 := v_pairs_5 + 1; end if;
      if v_distance <= 1 then v_pairs_1 := v_pairs_1 + 1; end if;

      v_pair := jsonb_build_object(
        'caso_a', v_prev.case_id,
        'caso_b', v_case_id,
        'fecha_a', v_prev.event_date,
        'fecha_b', v_date,
        'distancia_km', v_distance
      );
      if v_nearest is null or v_distance < (v_nearest->>'distancia_km')::double precision then
        v_nearest := v_pair;
      end if;
      if v_distance <= 5 then
        v_close := v_close || jsonb_build_array(v_pair);
        select coalesce(jsonb_agg(value order by (value->>'distancia_km')::double precision), '[]'::jsonb)
          into v_close
        from (
          select value from jsonb_array_elements(v_close)
          order by (value->>'distancia_km')::double precision
          limit 12
        ) closest;
      end if;
    end loop;

    insert into public.renou_ai_job_geo_points(
      job_id,case_id,lat_text,lon_text,event_date,lat,lon,x,y,z,cell_x,cell_y,cell_z
    ) values (
      p_job_id,v_case_id,v_lat_text,v_lon_text,v_date,v_lat,v_lon,v_x,v_y,v_z,v_cx,v_cy,v_cz
    ) on conflict (job_id,case_id) do nothing;
  end loop;

  update public.renou_ai_jobs
  set geo_cases_with_coordinates = geo_cases_with_coordinates + v_with_coords,
      geo_cases_without_coordinates = geo_cases_without_coordinates + v_without_coords,
      geo_invalid_coordinates = geo_invalid_coordinates + v_invalid,
      geo_pairs_1km = geo_pairs_1km + v_pairs_1,
      geo_pairs_5km = geo_pairs_5km + v_pairs_5,
      geo_pairs_10km = geo_pairs_10km + v_pairs_10,
      geo_pairs_25km = geo_pairs_25km + v_pairs_25,
      geo_nearest_pair = v_nearest,
      geo_close_pairs = v_close,
      updated_at = now()
  where id = p_job_id;

  return jsonb_build_object(
    'total_casos_con_coordenadas', v_job.geo_cases_with_coordinates + v_with_coords,
    'total_casos_sin_coordenadas', v_job.geo_cases_without_coordinates + v_without_coords,
    'coordenadas_presentes_pero_invalidas', v_job.geo_invalid_coordinates + v_invalid,
    'pares_a_menos_de_1_km', v_job.geo_pairs_1km + v_pairs_1,
    'pares_a_menos_de_5_km', v_job.geo_pairs_5km + v_pairs_5,
    'pares_a_menos_de_10_km', v_job.geo_pairs_10km + v_pairs_10,
    'pares_a_menos_de_25_km', v_job.geo_pairs_25km + v_pairs_25,
    'par_mas_cercano', v_nearest,
    'ejemplos_pares_hasta_5_km', v_close,
    'nota', 'Proximidad geográfica entre ubicaciones de incidentes; no demuestra causalidad ni identifica personas.'
  );
end;
$function$;

revoke all on function public.renou_ai_add_geo_points(uuid, uuid, jsonb)
  from public, anon, authenticated;
grant execute on function public.renou_ai_add_geo_points(uuid, uuid, jsonb)
  to service_role;

-- Guarda una página analizada y avanza el cursor en una sola transacción.
-- Impide perder páginas si un worker falla entre la escritura del lote y el avance.
drop function if exists public.renou_ai_commit_batch(uuid, text, text, boolean, text[], text, integer, integer, integer, integer);
create or replace function public.renou_ai_commit_batch(
  p_job_id uuid,
  p_lease_token uuid,
  p_expected_cursor text,
  p_next_cursor text,
  p_has_more boolean,
  p_case_ids text[],
  p_summary text,
  p_prompt_tokens integer default null,
  p_output_tokens integer default null,
  p_total_tokens integer default null,
  p_provider_latency_ms integer default null
)
returns jsonb
language plpgsql
volatile
security invoker
set search_path = public, pg_temp
as $function$
declare
  v_job public.renou_ai_jobs%rowtype;
  v_batch_number integer;
  v_count integer;
begin
  if p_case_ids is null or cardinality(p_case_ids) < 1 or cardinality(p_case_ids) > 50 then
    raise exception 'Lote de expedientes inválido' using errcode = '22023';
  end if;
  if p_summary is null or length(btrim(p_summary)) < 1 or length(p_summary) > 12000 then
    raise exception 'Síntesis fuera de rango' using errcode = '22023';
  end if;
  if p_has_more and (p_next_cursor is null or length(p_next_cursor) < 1) then
    raise exception 'Falta el cursor de continuación' using errcode = '22023';
  end if;
  if p_prompt_tokens < 0 or p_output_tokens < 0 or p_total_tokens < 0 or p_provider_latency_ms < 0 then
    raise exception 'Métricas inválidas' using errcode = '22023';
  end if;

  select * into v_job
  from public.renou_ai_jobs
  where id = p_job_id
  for update;

  if not found or v_job.status <> 'processing' or v_job.lease_until is null or v_job.lease_until <= now() or v_job.lease_token is distinct from p_lease_token then
    raise exception 'Trabajo no reclamado, lease vencido o token obsoleto' using errcode = '40001';
  end if;
  if v_job.cursor_after_id is distinct from p_expected_cursor then
    raise exception 'El cursor del trabajo cambió; no se confirma el lote' using errcode = '40001';
  end if;

  v_batch_number := v_job.batches_processed + 1;

  insert into public.renou_ai_job_batches(
    job_id, batch_number, first_case_id, last_case_id, case_ids,
    cases_count, partial_analysis, prompt_tokens, output_tokens,
    total_tokens, provider_latency_ms
  ) values (
    p_job_id, v_batch_number, p_case_ids[1], p_case_ids[cardinality(p_case_ids)],
    p_case_ids, cardinality(p_case_ids), left(btrim(p_summary), 4000),
    p_prompt_tokens, p_output_tokens, p_total_tokens, p_provider_latency_ms
  );

  update public.renou_ai_jobs
  set cursor_after_id = p_next_cursor,
      cases_scanned = cases_scanned + cardinality(p_case_ids),
      pages_processed = pages_processed + 1,
      batches_processed = batches_processed + 1,
      running_summary = btrim(p_summary),
      final_answer = case when p_has_more then null else btrim(p_summary) end,
      status = case when p_has_more then 'queued' else 'completed' end,
      lease_until = null,
      completed_at = case when p_has_more then null else now() end,
      updated_at = now(),
      last_error_code = null
  where id = p_job_id;

  return jsonb_build_object(
    'committed', true,
    'batch_number', v_batch_number,
    'cases_scanned', v_job.cases_scanned + cardinality(p_case_ids),
    'status', case when p_has_more then 'queued' else 'completed' end
  );
end;
$function$;

revoke all on function public.renou_ai_commit_batch(uuid, uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_commit_batch(uuid, uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
  to service_role;

commit;

-- Política de operación:
-- 1. La API crea el trabajo con un token aleatorio; solo almacena SHA-256(token) y fija snapshot_until_id al ID máximo existente.
-- 2. Cada ejecución del worker reclama el trabajo con renou_ai_claim_job.
-- 3. Lee una página de casos, analiza ese lote y guarda IDs + síntesis parcial.
-- 4. Actualiza cursor/contadores y libera lease para la siguiente ejecución.
-- 5. Solo marca completed cuando no hay más páginas y la síntesis final fue guardada.
-- 6. Los errores transitorios liberan el lease; los permanentes marcan failed.
-- 7. La limpieza de trabajos vencidos debe programarse aparte.
