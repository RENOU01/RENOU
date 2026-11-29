-- RENOU AI: verificación posterior a aplicar las migraciones de preparación
-- Solo consulta existencia, permisos y estado de activación. No lee casos ni datos personales.

select
  to_regprocedure('public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)') is not null
    as paginacion_creada,
  has_function_privilege('anon',
    'public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)', 'EXECUTE')
    as paginacion_anon,
  has_function_privilege('authenticated',
    'public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)', 'EXECUTE')
    as paginacion_authenticated,
  has_function_privilege('service_role',
    'public.renou_ai_get_cases_page(uuid,integer,text,text,timestamp with time zone)', 'EXECUTE')
    as paginacion_service_role;

select
  to_regprocedure('public.renou_ai_consume_rate_limit(text,integer)') is not null
    as rate_limit_creado,
  has_function_privilege('anon',
    'public.renou_ai_consume_rate_limit(text,integer)', 'EXECUTE')
    as rate_limit_anon,
  has_function_privilege('authenticated',
    'public.renou_ai_consume_rate_limit(text,integer)', 'EXECUTE')
    as rate_limit_authenticated,
  has_function_privilege('service_role',
    'public.renou_ai_consume_rate_limit(text,integer)', 'EXECUTE')
    as rate_limit_service_role;

select
  c.relrowsecurity as rls_habilitado,
  has_table_privilege('anon','public.renou_ai_rate_limits','SELECT') as tabla_anon_select,
  has_table_privilege('authenticated','public.renou_ai_rate_limits','SELECT') as tabla_authenticated_select,
  has_table_privilege('service_role','public.renou_ai_rate_limits','SELECT') as tabla_service_role_select
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname='public' and c.relname='renou_ai_rate_limits';

select enabled_public, enabled_research
from public.renou_ai_config
where id=1;


-- Verifica que la proyección de casos incluya los campos no personales del formulario.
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
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.
F2'$q$ in definition) > 0 as incluye_f2,
  position($q$'I1'$q$ in definition) > 0 as incluye_i1,
  position($q$'I2'$q$ in definition) > 0 as incluye_i2,
  position($q$'I3'$q$ in definition) > 0 as incluye_i3,
  position($q$'I4'$q$ in definition) > 0 as incluye_i4,
  position($q$'J1'$q$ in definition) > 0 as incluye_j1,
  position($q$'video_link'$q$ in definition) > 0 as incluye_video_link,
  position($q$'media_count'$q$ in definition) > 0 as incluye_conteo_adjuntos
from fn;

-- Telemetría: tabla privada, RLS activa y solo service_role con permiso de inserción.
select
  to_regclass('public.renou_ai_usage_events') is not null as telemetria_creada,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_usage_events')), false)
    as telemetria_rls_habilitado,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('anon','public.renou_ai_usage_events','SELECT') end as telemetria_anon_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('authenticated','public.renou_ai_usage_events','SELECT') end as telemetria_authenticated_select,
  case when to_regclass('public.renou_ai_usage_events') is null then false
    else has_table_privilege('service_role','public.renou_ai_usage_events','INSERT') end as telemetria_service_role_insert;

-- Valores esperados:
-- paginacion_creada=true; paginacion_anon=false; paginacion_authenticated=false;
-- paginacion_service_role=true.
-- rate_limit_creado=true; rate_limit_anon=false; rate_limit_authenticated=false;
-- rate_limit_service_role=true.
-- rls_habilitado=true; tabla_anon_select=false; tabla_authenticated_select=false;
-- tabla_service_role_select=true.
-- enabled_public=false y enabled_research=false.

-- Proyección: todos los campos de control deben ser true.
-- Telemetría: telemetria_creada=true; RLS=true; anon/authenticated SELECT=false; service_role INSERT=true.

-- Estado y permisos del procesamiento durable.
select
  to_regclass('public.renou_ai_jobs') is not null as jobs_table_created,
  to_regclass('public.renou_ai_job_batches') is not null as batches_table_created,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_jobs')),false) as jobs_rls,
  coalesce((select relrowsecurity from pg_class where oid=to_regclass('public.renou_ai_job_batches')),false) as batches_rls,
  case when to_regclass('public.renou_ai_jobs') is null then false else has_table_privilege('anon','public.renou_ai_jobs','SELECT') end as jobs_anon_select,
  case when to_regclass('public.renou_ai_job_batches') is null then false else has_table_privilege('authenticated','public.renou_ai_job_batches','SELECT') end as batches_authenticated_select;

select
  to_regprocedure('public.renou_ai_claim_job(uuid,integer)') is not null as claim_job_created,
  to_regprocedure('public.renou_ai_commit_batch(uuid,uuid,text,text,boolean,text[],text,integer,integer,integer,integer)') is not null as commit_batch_created;

select
  to_regprocedure('public.renou_ai_add_geo_points(uuid,uuid,jsonb)') is not null as geo_aggregation_created,
  to_regprocedure('public.renou_ai_claim_job(uuid,integer)') is not null as claim_job_created,
  to_regprocedure('public.renou_ai_commit_batch(uuid,text,text,boolean,text[],text,integer,integer,integer,integer)') is not null as commit_batch_created,
  to_regclass('public.renou_ai_job_geo_points') is not null as geo_points_table_created;

select to_regprocedure('public.renou_ai_cleanup_expired_jobs(integer)') is not null as cleanup_jobs_created;
