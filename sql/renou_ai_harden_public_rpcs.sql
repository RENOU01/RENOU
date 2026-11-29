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
revoke execute on function public.admin_crear_investigador(text,text,text,text,text,text,boolean) from public, anon;
revoke execute on function public.admin_desactivar_investigador(uuid) from anon;

commit;
