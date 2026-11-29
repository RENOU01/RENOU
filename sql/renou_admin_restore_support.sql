-- RENOU: restauración administrativa segura de tablas auxiliares del backup.
begin;

create or replace function public.admin_restaurar_backup_registro(
  p_tabla text,
  p_registro jsonb
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_investigador public.investigadores%rowtype;
  v_agrupacion public.agrupaciones%rowtype;
  v_log public.actividad_log%rowtype;
  v_rows integer;
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado: se requiere un administrador activo'
      using errcode = '42501';
  end if;
  if p_registro is null or jsonb_typeof(p_registro) <> 'object'
     or octet_length(p_registro::text) > 100000 then
    raise exception 'Registro de backup inválido'
      using errcode = '22023';
  end if;

  case p_tabla
    when 'investigadores' then
      v_investigador := jsonb_populate_record(null::public.investigadores, p_registro);
      if v_investigador.id is null or v_investigador.nombre is null then
        raise exception 'Perfil de investigador incompleto' using errcode = '22023';
      end if;
      insert into public.investigadores (
        id,nombre,rol,telefono,email_contacto,es_admin,activo,created_at,grupo,orden,foto_url
      ) values (
        v_investigador.id,v_investigador.nombre,v_investigador.rol,v_investigador.telefono,
        v_investigador.email_contacto,v_investigador.es_admin,v_investigador.activo,
        v_investigador.created_at,v_investigador.grupo,v_investigador.orden,v_investigador.foto_url
      )
      on conflict (id) do update set
        nombre=excluded.nombre, rol=excluded.rol, telefono=excluded.telefono,
        email_contacto=excluded.email_contacto, es_admin=excluded.es_admin,
        activo=excluded.activo, created_at=excluded.created_at, grupo=excluded.grupo,
        orden=excluded.orden, foto_url=excluded.foto_url;
      get diagnostics v_rows = row_count;
      return v_rows > 0;

    when 'agrupaciones' then
      v_agrupacion := jsonb_populate_record(null::public.agrupaciones, p_registro);
      if v_agrupacion.id is null or v_agrupacion.nombre is null then
        raise exception 'Agrupación incompleta' using errcode = '22023';
      end if;
      insert into public.agrupaciones (
        id,nombre,descripcion,email,activa,orden,created_at,logo_url,website,telefono
      ) values (
        v_agrupacion.id,v_agrupacion.nombre,v_agrupacion.descripcion,v_agrupacion.email,
        v_agrupacion.activa,v_agrupacion.orden,v_agrupacion.created_at,
        v_agrupacion.logo_url,v_agrupacion.website,v_agrupacion.telefono
      )
      on conflict (id) do update set
        nombre=excluded.nombre, descripcion=excluded.descripcion, email=excluded.email,
        activa=excluded.activa, orden=excluded.orden, created_at=excluded.created_at,
        logo_url=excluded.logo_url, website=excluded.website, telefono=excluded.telefono;
      get diagnostics v_rows = row_count;
      return v_rows > 0;

    when 'actividad_log' then
      v_log := jsonb_populate_record(null::public.actividad_log, p_registro);
      if v_log.id is null or v_log.accion is null then
        raise exception 'Registro de actividad incompleto' using errcode = '22023';
      end if;
      insert into public.actividad_log (
        id,created_at,investigador_id,investigador_nombre,accion,caso_id,detalle
      ) values (
        v_log.id,v_log.created_at,v_log.investigador_id,v_log.investigador_nombre,
        v_log.accion,v_log.caso_id,v_log.detalle
      )
      on conflict (id) do nothing;
      get diagnostics v_rows = row_count;
      return v_rows > 0;

    else
      raise exception 'Tabla no permitida para restauración: %', p_tabla
        using errcode = '22023';
  end case;
end;
$function$;

revoke all on function public.admin_restaurar_backup_registro(text,jsonb) from public, anon;
grant execute on function public.admin_restaurar_backup_registro(text,jsonb) to authenticated;

create or replace function public.admin_sincronizar_secuencias_backup()
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_sequence text;
  v_max bigint;
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado: se requiere un administrador activo'
      using errcode = '42501';
  end if;

  v_sequence := pg_get_serial_sequence('public.agrupaciones','id');
  if v_sequence is not null then
    select coalesce(max(id),0) into v_max from public.agrupaciones;
    perform setval(v_sequence, greatest(v_max,1), v_max > 0);
  end if;

  v_sequence := pg_get_serial_sequence('public.actividad_log','id');
  if v_sequence is not null then
    select coalesce(max(id),0) into v_max from public.actividad_log;
    perform setval(v_sequence, greatest(v_max,1), v_max > 0);
  end if;
end;
$function$;

revoke all on function public.admin_sincronizar_secuencias_backup() from public, anon;
grant execute on function public.admin_sincronizar_secuencias_backup() to authenticated;

commit;
