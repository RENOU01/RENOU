-- RENOU: limitar cargas públicas de medios a casos recién creados y no publicados.
-- La lectura pública del bucket se conserva; el borrado requiere investigador activo autorizado.
begin;

create or replace function public.can_upload_case_media(p_object_name text)
returns boolean
language plpgsql
stable
security definer
set search_path = public, storage, pg_temp
as $function$
declare
  v_case_id text;
begin
  if p_object_name is null
     or p_object_name !~ '^[A-Za-z0-9_-]{5,128}/[A-Za-z0-9_-]+\.[A-Za-z0-9]{1,10}$'
  then
    return false;
  end if;
  v_case_id := split_part(p_object_name, '/', 1);
  return exists (
    select 1 from public.avistamientos a
    where a.id = v_case_id
      and a.publicado is false
      and a.created_at >= now() - interval '24 hours'
  );
end;
$function$;

revoke all on function public.can_upload_case_media(text) from public;
grant execute on function public.can_upload_case_media(text) to anon, authenticated;

drop policy if exists "Upload público renou-media" on storage.objects;
create policy "Upload público solo a casos nuevos"
on storage.objects
for insert
to public
with check (
  bucket_id = 'renou-media'
  and public.can_upload_case_media(name)
);

drop policy if exists "Investigadores eliminan archivos" on storage.objects;

commit;
