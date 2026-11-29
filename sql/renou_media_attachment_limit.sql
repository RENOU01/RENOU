-- RENOU: admitir hasta 40 evidencias por expediente, como permite el formulario.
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
