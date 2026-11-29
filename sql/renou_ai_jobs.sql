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
  access_token_hash text not null,
  question text not null check (char_length(question) between 1 and 2000),
  status text not null default 'queued'
    check (status in ('queued', 'processing', 'completed', 'failed')),
  cursor_after_id text null,
  snapshot_until_id text null,
  cases_scanned integer not null default 0 check (cases_scanned >= 0),
  pages_processed integer not null default 0 check (pages_processed >= 0),
  batches_processed integer not null default 0 check (batches_processed >= 0),
  lease_until timestamptz null,
  attempts integer not null default 0 check (attempts >= 0),
  last_error_code text null,
  running_summary text null,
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

alter table public.renou_ai_jobs enable row level security;
alter table public.renou_ai_job_batches enable row level security;

revoke all on table public.renou_ai_jobs from public, anon, authenticated;
revoke all on table public.renou_ai_job_batches from public, anon, authenticated;
grant select, insert, update, delete on table public.renou_ai_jobs to service_role;
grant select, insert, update, delete on table public.renou_ai_job_batches to service_role;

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


-- Guarda una página analizada y avanza el cursor en una sola transacción.
-- Impide perder páginas si un worker falla entre la escritura del lote y el avance.
create or replace function public.renou_ai_commit_batch(
  p_job_id uuid,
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

  if not found or v_job.status <> 'processing' or v_job.lease_until is null or v_job.lease_until <= now() then
    raise exception 'Trabajo no reclamado o lease vencido' using errcode = '40001';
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
    p_case_ids, cardinality(p_case_ids), btrim(p_summary),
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

revoke all on function public.renou_ai_commit_batch(uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
  from public, anon, authenticated;
grant execute on function public.renou_ai_commit_batch(uuid, text, text, boolean, text[], text, integer, integer, integer, integer)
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
