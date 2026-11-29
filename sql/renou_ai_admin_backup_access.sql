-- RENOU: proteger la vista de respaldo con una RPC exclusiva para administradores activos.
-- El backup del navegador utiliza esta RPC en lugar de consultar la vista directamente.
begin;

create or replace function public.admin_exportar_avistamientos_audip(
  p_limit integer default 500,
  p_after_id text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $function$
declare
  v_is_active_admin boolean := false;
  v_result jsonb;
begin
  select exists (
    select 1
    from public.investigadores i
    where i.id = auth.uid()
      and i.activo is true
      and i.es_admin is true
  ) into v_is_active_admin;

  if not v_is_active_admin then
    raise exception 'Acceso denegado: se requiere un administrador activo'
      using errcode = '42501';
  end if;

  if p_limit is null or p_limit < 1 or p_limit > 500 then
    raise exception 'p_limit debe estar entre 1 y 500'
      using errcode = '22023';
  end if;

  if p_after_id is not null and length(p_after_id) > 128 then
    raise exception 'Cursor inválido'
      using errcode = '22023';
  end if;

  with candidates as (
    select v.id, to_jsonb(v) as row_data
    from public.avistamientos_audip v
    where p_after_id is null or v.id > p_after_id
    order by v.id asc
    limit p_limit + 1
  ),
  page as (
    select id, row_data
    from candidates
    order by id asc
    limit p_limit
  )
  select jsonb_build_object(
    'records', coalesce(
      (select jsonb_agg(page.row_data order by page.id) from page),
      '[]'::jsonb
    ),
    'has_more', (select count(*) > p_limit from candidates),
    'next_id', (select page.id from page order by page.id desc limit 1)
  ) into v_result;

  return v_result;
end;
$function$;

revoke all on function public.admin_exportar_avistamientos_audip(integer, text)
  from public, anon, authenticated;
grant execute on function public.admin_exportar_avistamientos_audip(integer, text)
  to authenticated;

revoke all privileges on table public.avistamientos_audip from anon, authenticated;
grant select on table public.avistamientos_audip to service_role;

commit;
