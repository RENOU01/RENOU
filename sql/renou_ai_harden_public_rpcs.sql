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
