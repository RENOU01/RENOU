CREATE OR REPLACE FUNCTION public.admin_actualizar_investigador(
  p_id uuid,
  p_nombre text,
  p_rol text,
  p_telefono text DEFAULT NULL::text,
  p_email_contacto text DEFAULT NULL::text,
  p_es_admin boolean DEFAULT false,
  p_activo boolean DEFAULT true
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado: solo administradores pueden editar investigadores';
  end if;

  if p_id = '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid
     and (select auth.uid()) is distinct from '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid then
    raise exception 'No puedes modificar al administrador raiz';
  end if;

  update public.investigadores set
    nombre = p_nombre,
    rol = p_rol,
    telefono = p_telefono,
    email_contacto = p_email_contacto,
    es_admin = p_es_admin,
    activo = p_activo
  where id = p_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_registrar_investigador(
  p_email text,
  p_nombre text,
  p_rol text DEFAULT 'Investigador'::text,
  p_telefono text DEFAULT NULL::text,
  p_email_contacto text DEFAULT NULL::text,
  p_es_admin boolean DEFAULT false
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  target_id uuid;
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado: solo administradores';
  end if;

  select id into target_id from auth.users where email = p_email;
  if not found then
    raise exception 'No existe un usuario con ese email en Supabase';
  end if;

  if target_id = '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid
     and (select auth.uid()) is distinct from '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid then
    raise exception 'No puedes modificar al administrador raiz';
  end if;

  insert into public.investigadores (id, nombre, rol, telefono, email_contacto, es_admin, activo)
  values (target_id, p_nombre, p_rol, p_telefono, p_email_contacto, p_es_admin, true)
  on conflict (id) do update set
    nombre = p_nombre,
    rol = p_rol,
    telefono = p_telefono,
    email_contacto = p_email_contacto,
    es_admin = p_es_admin,
    activo = true;

  return json_build_object('ok', true, 'id', target_id);
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_registrar_investigador(
  p_email text,
  p_nombre text,
  p_rol text DEFAULT 'Investigador'::text,
  p_telefono text DEFAULT NULL::text,
  p_email_contacto text DEFAULT NULL::text,
  p_es_admin boolean DEFAULT false,
  p_grupo text DEFAULT 'Independiente'::text,
  p_orden integer DEFAULT 99,
  p_foto_url text DEFAULT NULL::text
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
declare
  target_id uuid;
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado';
  end if;

  select id into target_id from auth.users where email = p_email;
  if not found then
    raise exception 'No existe un usuario con ese email en Supabase';
  end if;

  if target_id = '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid
     and (select auth.uid()) is distinct from '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid then
    raise exception 'No puedes modificar al administrador raiz';
  end if;

  insert into public.investigadores (
    id, nombre, rol, telefono, email_contacto, es_admin, activo, grupo, orden, foto_url
  )
  values (
    target_id, p_nombre, p_rol, p_telefono, p_email_contacto, p_es_admin, true, p_grupo, p_orden, p_foto_url
  )
  on conflict (id) do update set
    nombre = p_nombre,
    rol = p_rol,
    telefono = p_telefono,
    email_contacto = p_email_contacto,
    es_admin = p_es_admin,
    activo = true,
    grupo = p_grupo,
    orden = p_orden,
    foto_url = coalesce(p_foto_url, investigadores.foto_url);

  return json_build_object('ok', true, 'id', target_id);
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_desactivar_investigador(p_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
begin
  if not public.renou_ai_is_admin() then
    raise exception 'Acceso denegado';
  end if;

  if p_id = (select auth.uid()) then
    raise exception 'No puedes desactivarte a ti mismo';
  end if;

  if p_id = '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid
     and (select auth.uid()) is distinct from '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid then
    raise exception 'No puedes desactivar al administrador raiz';
  end if;

  update public.investigadores set activo = false where id = p_id;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_restaurar_backup_registro(p_tabla text, p_registro jsonb)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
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

      if v_investigador.id = '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid
         and (select auth.uid()) is distinct from '07a00c18-2092-43e9-9b0a-11b63b061a0f'::uuid then
        raise exception 'Solo el administrador raiz puede restaurar su propio perfil';
      end if;

      insert into public.investigadores (
        id, nombre, rol, telefono, email_contacto, es_admin, activo, created_at, grupo, orden, foto_url
      ) values (
        v_investigador.id, v_investigador.nombre, v_investigador.rol, v_investigador.telefono,
        v_investigador.email_contacto, v_investigador.es_admin, v_investigador.activo,
        v_investigador.created_at, v_investigador.grupo, v_investigador.orden, v_investigador.foto_url
      )
      on conflict (id) do update set
        nombre = excluded.nombre, rol = excluded.rol, telefono = excluded.telefono,
        email_contacto = excluded.email_contacto, es_admin = excluded.es_admin,
        activo = excluded.activo, created_at = excluded.created_at, grupo = excluded.grupo,
        orden = excluded.orden, foto_url = excluded.foto_url;
      get diagnostics v_rows = row_count;
      return v_rows > 0;

    when 'agrupaciones' then
      v_agrupacion := jsonb_populate_record(null::public.agrupaciones, p_registro);
      if v_agrupacion.id is null or v_agrupacion.nombre is null then
        raise exception 'Agrupación incompleta' using errcode = '22023';
      end if;
      insert into public.agrupaciones (
        id, nombre, descripcion, email, activa, orden, created_at, logo_url, website, telefono
      ) values (
        v_agrupacion.id, v_agrupacion.nombre, v_agrupacion.descripcion, v_agrupacion.email,
        v_agrupacion.activa, v_agrupacion.orden, v_agrupacion.created_at,
        v_agrupacion.logo_url, v_agrupacion.website, v_agrupacion.telefono
      )
      on conflict (id) do update set
        nombre = excluded.nombre, descripcion = excluded.descripcion, email = excluded.email,
        activa = excluded.activa, orden = excluded.orden, created_at = excluded.created_at,
        logo_url = excluded.logo_url, website = excluded.website, telefono = excluded.telefono;
      get diagnostics v_rows = row_count;
      return v_rows > 0;

    when 'actividad_log' then
      v_log := jsonb_populate_record(null::public.actividad_log, p_registro);
      if v_log.id is null or v_log.accion is null then
        raise exception 'Registro de actividad incompleto' using errcode = '22023';
      end if;
      insert into public.actividad_log (
        id, created_at, investigador_id, investigador_nombre, accion, caso_id, detalle
      ) values (
        v_log.id, v_log.created_at, v_log.investigador_id, v_log.investigador_nombre,
        v_log.accion, v_log.caso_id, v_log.detalle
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
