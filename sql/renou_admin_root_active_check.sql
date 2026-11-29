-- RENOU: el vaciado de base requiere que la cuenta raíz siga activa y con privilegio de administrador.
begin;
do $block$
declare
  v_definition text;
begin
  v_definition := pg_get_functiondef('public.admin_vaciar_bd()'::regprocedure);
  if position('public.renou_ai_is_admin()' in v_definition) = 0 then
    if position('OR auth.uid() <>' in v_definition) = 0 then
      raise exception 'No se reconoce la condición de administrador raíz; se cancela el cambio';
    end if;
    v_definition := replace(
      v_definition,
      'OR auth.uid() <>',
      'OR NOT public.renou_ai_is_admin()' || E'\n       OR auth.uid() <>'
    );
    execute v_definition;
  end if;
end;
$block$;
commit;
