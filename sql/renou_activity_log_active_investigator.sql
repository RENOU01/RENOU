-- RENOU: impedir que usuarios autenticados sin perfil activo falsifiquen el registro de actividad.
begin;
create or replace function public.registrar_actividad(
  p_accion text,
  p_caso_id text default null,
  p_detalle text default null
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $function$
declare
  inv_nombre text;
begin
  if auth.uid() is null then
    raise exception 'Usuario no autenticado' using errcode = '42501';
  end if;

  select i.nombre
    into inv_nombre
  from public.investigadores i
  where i.id = auth.uid()
    and i.activo is true;

  if not found then
    raise exception 'Solo investigadores activos pueden registrar actividad'
      using errcode = '42501';
  end if;

  if p_accion is null or length(p_accion) > 100
     or (p_caso_id is not null and length(p_caso_id) > 128)
     or (p_detalle is not null and length(p_detalle) > 2000) then
    raise exception 'Datos de actividad inválidos' using errcode = '22023';
  end if;

  insert into public.actividad_log
    (investigador_id, investigador_nombre, accion, caso_id, detalle)
  values
    (auth.uid(), inv_nombre, p_accion, p_caso_id, p_detalle);
end;
$function$;
revoke all on function public.registrar_actividad(text, text, text)
  from public, anon, authenticated;
grant execute on function public.registrar_actividad(text, text, text)
  to authenticated, service_role;
commit;
