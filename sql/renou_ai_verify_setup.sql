-- RENOU AI: verificación posterior a aplicar las migraciones de preparación.
-- Solo consulta estructura, permisos y banderas; no lee expedientes ni datos personales.

select
  to_regprocedure('public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)') is not null as paginacion_creada,
  has_function_privilege('anon','public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)','EXECUTE') as paginacion_anon,
  has_function_privilege('authenticated','public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)','EXECUTE') as paginacion_authenticated,
  has_function_privilege('service_role','public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)','EXECUTE') as paginacion_service_role;

select
  to_regprocedure('public.renou_ai_consume_rate_limit(text,integer)') is not null as rate_limit_creado,
  has_function_privilege('anon','public.renou_ai_consume_rate_limit(text,integer)','EXECUTE') as rate_limit_anon,
  has_function_privilege('authenticated','public.renou_ai_consume_rate_limit(text,integer)','EXECUTE') as rate_limit_authenticated,
  has_function_privilege('service_role','public.renou_ai_consume_rate_limit(text,integer)','EXECUTE') as rate_limit_service_role;

select
  to_regclass('public.renou_ai_rate_limits') is not null as rate_table_created,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_rate_limits')),false) as rate_rls,
  case when to_regclass('public.renou_ai_rate_limits') is null then false else has_table_privilege('anon','public.renou_ai_rate_limits','SELECT') end as rate_anon_select,
  case when to_regclass('public.renou_ai_rate_limits') is null then false else has_table_privilege('authenticated','public.renou_ai_rate_limits','SELECT') end as rate_authenticated_select,
  case when to_regclass('public.renou_ai_rate_limits') is null then false else has_table_privilege('service_role','public.renou_ai_rate_limits','SELECT') end as rate_service_select;

with fn as (
  select coalesce(
    pg_get_functiondef(to_regprocedure('public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)')),
    ''
  ) as definition
)
select
  position($q$'F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_available'$q$ in definition) > 0 as incluye_disponibilidad_video,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

select
  to_regclass('public.renou_ai_usage_events') is not null as telemetry_table_created,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')),false) as telemetry_rls,
  case when to_regclass('public.renou_ai_usage_events') is null then false else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetry_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetry_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetry_service_insert;

select
  to_regclass('public.renou_ai_jobs') is not null as jobs_table_created,
  to_regclass('public.renou_ai_job_batches') is not null as batches_table_created,
  to_regclass('public.renou_ai_job_geo_points') is not null as geo_points_table_created,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_jobs')),false) as jobs_rls,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_job_batches')),false) as batches_rls,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_job_geo_points')),false) as geo_points_rls,
  case when to_regclass('public.renou_ai_jobs') is null then false else has_table_privilege('anon','public.renou_ai_jobs','SELECT') end as jobs_anon_select,
  case when to_regclass('public.renou_ai_job_batches') is null then false else has_table_privilege('authenticated','public.renou_ai_job_batches','SELECT') end as batches_authenticated_select,
  case when to_regclass('public.renou_ai_job_geo_points') is null then false else has_table_privilege('anon','public.renou_ai_job_geo_points','SELECT') end as geo_anon_select;

select
  to_regprocedure('public.renou_ai_claim_job(uuid,integer)') is not null as claim_job_created,
  to_regprocedure('public.renou_ai_commit_batch(uuid,uuid,text,text,boolean,text[],text,integer,integer,integer,integer)') is not null as commit_batch_created,
  to_regprocedure('public.renou_ai_add_geo_points(uuid,uuid,jsonb)') is not null as geo_aggregation_created,
  to_regprocedure('public.renou_ai_cleanup_expired_jobs(integer)') is not null as cleanup_jobs_created;

select enabled_public, enabled_research
from public.renou_ai_config
where id=1;

-- Valores esperados:
-- Las funciones de paginación, rate-limit, claim, commit y geoespacial solo son ejecutables por service_role.
-- RLS de tablas de límites, telemetría, trabajos, lotes y puntos GPS: true.
-- SELECT de anon/authenticated sobre tablas privadas: false.
-- enabled_public=false y enabled_research=false hasta autorización expresa.

select
  to_regclass('public.renou_ai_worker_heartbeat') is not null as worker_heartbeat_table_created,
  to_regprocedure('public.renou_ai_record_worker_heartbeat(text)') is not null as worker_heartbeat_rpc_created,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_worker_heartbeat')),false) as worker_heartbeat_rls,
  case when to_regclass('public.renou_ai_worker_heartbeat') is null then false else has_table_privilege('anon','public.renou_ai_worker_heartbeat','SELECT') end as worker_heartbeat_anon_select;
