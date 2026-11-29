-- RENOU: cerrar rutas antiguas de alta sin CAPTCHA y RPC administrativas anónimas.
begin;

do $block$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as signature
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'crear_avistamiento'
      and position('p_captcha_token' in pg_get_function_identity_arguments(p.oid)) = 0
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f.signature);
  end loop;
end;
$block$;

revoke execute on function public.verificar_captcha(text) from public, anon, authenticated;
revoke execute on function public.registrar_actividad(text,text,text) from public, anon;
revoke execute on function public.admin_crear_investigador(text,text,text,text,text,text,boolean) from public, anon;
revoke execute on function public.admin_desactivar_investigador(uuid) from anon;

commit;

-- Las operaciones de gestión requieren administrador activo, no solo es_admin=true.
do $block$
declare
  f record;
  v_definition text;
begin
  for f in
    select p.oid
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname in (
        'admin_actualizar_investigador',
        'admin_crear_investigador',
        'admin_desactivar_investigador',
        'admin_registrar_investigador'
      )
  loop
    v_definition := pg_get_functiondef(f.oid);
    v_definition := regexp_replace(
      v_definition,
      'select es_admin into is_admin from public\.investigadores where id = (auth\.uid\(\)|caller_id);\s*if not found or not is_admin then',
      'if not public.renou_ai_is_admin() then',
      'gi'
    );
    execute v_definition;
  end loop;
end;
$block$;


-- Las cargas públicas quedan limitadas a casos recientes no publicados y URLs del bucket propio.
create or replace function public.adjuntar_media(p_id text, p_urls text[])
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  v_prefix text;
  v_existing_count integer;
begin
  if p_id is null or length(p_id) < 5 or length(p_id) > 128 then
    raise exception 'ID de caso inválido' using errcode = '22023';
  end if;
  if p_urls is null or cardinality(p_urls) < 1 or cardinality(p_urls) > 40 then
    raise exception 'Cantidad de archivos inválida' using errcode = '22023';
  end if;
  if exists (
    select 1 from unnest(p_urls) as u(url)
    group by url having count(*) > 1
  ) then
    raise exception 'Hay archivos duplicados en la solicitud' using errcode = '22023';
  end if;
  v_prefix := 'https://utpgxsierjklrqnexeqt.supabase.co/storage/v1/object/public/renou-media/' || p_id || '/';
  if exists (
    select 1 from unnest(p_urls) as u(url)
    where url is null or length(url) > 2048
       or left(url, length(v_prefix)) <> v_prefix
       or substring(url from length(v_prefix) + 1) !~ '^[A-Za-z0-9_-]+[.][A-Za-z0-9]{1,10}$'
  ) then
    raise exception 'Solo se permiten archivos del bucket renou-media asociados al caso' using errcode = '22023';
  end if;
  select cardinality(coalesce(media_urls, '{}'::text[]))
  into v_existing_count
  from public.avistamientos
  where id = p_id and publicado is false
    and created_at >= now() - interval '24 hours'
  for update;
  if not found then
    raise exception 'Caso inexistente, publicado o fuera de la ventana de carga' using errcode = '42501';
  end if;
  if v_existing_count + cardinality(p_urls) > 40 then
    raise exception 'El reporte no puede superar 40 archivos adjuntos' using errcode = '22023';
  end if;
  update public.avistamientos
  set media_urls = coalesce(media_urls, '{}'::text[]) || p_urls
  where id = p_id;
end;
$function$;

create or replace function public.guardar_meta_ip(p_id text, p_ip text, p_ciudad text, p_pais text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
begin
  if p_id is null or length(p_id) < 5 or length(p_id) > 128 then
    raise exception 'ID de caso inválido' using errcode = '22023';
  end if;
  if p_ip is not null and length(p_ip) > 45 then
    raise exception 'IP inválida' using errcode = '22023';
  end if;
  if p_ciudad is not null and length(p_ciudad) > 120 then
    raise exception 'Ciudad inválida' using errcode = '22023';
  end if;
  if p_pais is not null and length(p_pais) > 120 then
    raise exception 'País inválido' using errcode = '22023';
  end if;
  if p_ip is not null then
    begin
      perform p_ip::inet;
    exception when others then
      raise exception 'IP inválida' using errcode = '22023';
    end;
  end if;
  update public.avistamientos
  set meta_ip = coalesce(p_ip, meta_ip),
      meta_ciudad_ip = p_ciudad,
      meta_pais_ip = p_pais
  where id = p_id and publicado is false
    and created_at >= now() - interval '24 hours';
  if not found then
    raise exception 'Caso inexistente, publicado o fuera de la ventana de metadatos' using errcode = '42501';
  end if;
end;
$function$;


-- La verificación real de hCaptcha se realiza en renou-submit-case.
-- Esta función SQL solo acepta la llamada interna autenticada con service_role.
create or replace function public.verificar_captcha(p_token text)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
begin
  return (auth.jwt() ->> 'role') = 'service_role'
     and p_token is not null
     and length(trim(p_token)) between 10 and 8192;
end;
$function$;

revoke all on function public.verificar_captcha(text) from public, anon, authenticated;
grant execute on function public.verificar_captcha(text) to service_role;

-- Ningún navegador llama directamente al alta. Solo la Edge Function, tras validar hCaptcha,
-- puede invocar la sobrecarga que recibe p_captcha_token.
do $block$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as signature,
           pg_get_function_identity_arguments(p.oid) as arguments
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'crear_avistamiento'
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f.signature);
    if position('p_captcha_token' in f.arguments) > 0 then
      execute format('grant execute on function %s to service_role', f.signature);
    end if;
  end loop;
end;
$block$;

-- Las RPC de metadatos y asociación de archivos solo se invocan desde la Edge Function
-- con service_role. El navegador ya no las llama directamente.
revoke all on function public.adjuntar_media(text, text[]) from public, anon, authenticated;
grant execute on function public.adjuntar_media(text, text[]) to service_role;

revoke all on function public.guardar_meta_ip(text, text, text, text) from public, anon, authenticated;
grant execute on function public.guardar_meta_ip(text, text, text, text) to service_role;



-- Repetir la revocación por catálogo para todas las sobrecargas antiguas:
-- solo la función con p_captcha_token queda ejecutable por service_role.
do $block$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as signature,
           pg_get_function_identity_arguments(p.oid) as arguments
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public'
      and p.proname = 'crear_avistamiento'
  loop
    execute format('revoke all on function %s from public, anon, authenticated', f.signature);
    if position('p_captcha_token' in f.arguments) > 0 then
      execute format('grant execute on function %s to service_role', f.signature);
    end if;
  end loop;
end;
$block$;

