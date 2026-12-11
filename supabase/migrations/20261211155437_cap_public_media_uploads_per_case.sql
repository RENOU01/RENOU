CREATE OR REPLACE FUNCTION private.can_upload_case_media(p_object_name text)
RETURNS boolean
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path TO 'public', 'storage', 'pg_temp'
AS $function$
DECLARE
  v_case_id text;
  v_existing_count integer;
BEGIN
  IF p_object_name IS NULL
     OR p_object_name !~ '^[A-Za-z0-9_-]{5,128}/[A-Za-z0-9_-]+[.][A-Za-z0-9]{1,10}$'
  THEN
    RETURN false;
  END IF;

  v_case_id := split_part(p_object_name, '/', 1);
  PERFORM pg_advisory_xact_lock(hashtextextended('renou-media:' || v_case_id, 0));

  IF NOT EXISTS (
    SELECT 1
    FROM public.avistamientos a
    WHERE a.id = v_case_id
      AND a.publicado IS FALSE
      AND a.created_at >= now() - interval '24 hours'
  ) THEN
    RETURN false;
  END IF;

  SELECT count(*)::integer
    INTO v_existing_count
  FROM storage.objects o
  WHERE o.bucket_id = 'renou-media'
    AND o.name LIKE v_case_id || '/%';

  RETURN v_existing_count < 40;
END;
$function$;