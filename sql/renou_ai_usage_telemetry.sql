-- RENOU AI: telemetría de consumo real del proveedor.
-- No almacena preguntas, respuestas, expedientes, coordenadas, IP ni identidad del usuario.
-- Aplicar únicamente cuando se autorice la migración; esta rama no modifica producción.

begin;

create table if not exists public.renou_ai_usage_events (
  request_id uuid primary key,
  scope text not null check (scope in ('public', 'research')),
  provider text not null check (provider = 'gemini'),
  model text not null,
  started_at timestamptz not null,
  completed_at timestamptz not null default now(),
  outcome text not null check (
    outcome in ('success', 'provider_http_error', 'timeout', 'network_error', 'invalid_response')
  ),
  http_status smallint,
  latency_ms integer not null check (latency_ms >= 0),
  provider_latency_ms integer not null check (provider_latency_ms >= 0),
  cases_scanned integer not null check (cases_scanned >= 0),
  pages_read integer not null check (pages_read >= 0),
  context_bytes integer not null check (context_bytes >= 0),
  prompt_tokens integer check (prompt_tokens is null or prompt_tokens >= 0),
  candidate_tokens integer check (candidate_tokens is null or candidate_tokens >= 0),
  thoughts_tokens integer check (thoughts_tokens is null or thoughts_tokens >= 0),
  cached_tokens integer check (cached_tokens is null or cached_tokens >= 0),
  total_tokens integer check (total_tokens is null or total_tokens >= 0),
  created_at timestamptz not null default now()
);

create index if not exists renou_ai_usage_events_created_at_idx
  on public.renou_ai_usage_events (created_at desc);

create index if not exists renou_ai_usage_events_outcome_created_at_idx
  on public.renou_ai_usage_events (outcome, created_at desc);

alter table public.renou_ai_usage_events enable row level security;
revoke all on table public.renou_ai_usage_events from public, anon, authenticated;
grant insert on table public.renou_ai_usage_events to service_role;

comment on table public.renou_ai_usage_events is
  'Métricas operativas Gemini RENOU AI; no contiene contenido de consultas ni datos personales.';
comment on column public.renou_ai_usage_events.prompt_tokens is
  'Tokens de entrada informados por usageMetadata de Gemini; NULL si el proveedor no los informa.';
comment on column public.renou_ai_usage_events.total_tokens is
  'Tokens totales informados por Gemini; nunca se estiman localmente.';

commit;
