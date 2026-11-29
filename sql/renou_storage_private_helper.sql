-- RENOU: mover el predicado SECURITY DEFINER del Storage a un esquema no expuesto por Data API.
begin;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated;

create or replace function private.can_upload_case_media(p_object_name text)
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
     or p_object_name !~ '^[A-Za-z0-9_-]{5,128}/[A-Za-z0-9_-]+[.][A-Za-z0-9]{1,10}$'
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

revoke all on function private.can_upload_case_media(text) from public;
grant execute on function private.can_upload_case_media(text) to anon, authenticated;

drop policy if exists "Upload público solo a casos nuevos" on storage.objects;
create policy "Upload público solo a casos nuevos"
on storage.objects
for insert
to public
with check (
  bucket_id = 'renou-media'
  and private.can_upload_case_media(name)
);

drop function if exists public.can_upload_case_media(text);

commit;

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

revoke all on function private.can_upload_case_media(text) from public;
grant execute on function private.can_upload_case_media(text) to anon, authenticated;

drop policy if exists "Upload público solo a casos nuevos" on storage.objects;
create policy "Upload público solo a casos nuevos"
on storage.objects
for insert
to public
with check (
  bucket_id = 'renou-media'
  and private.can_upload_case_media(name)
);

drop function if exists public.can_upload_case_media(text);

commit;
