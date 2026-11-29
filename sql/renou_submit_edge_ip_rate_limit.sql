-- No identificar al usuario por inet_client_addr(): es la IP del pool de PostgREST.
-- La Edge Function aplica el límite horario usando cf-connecting-ip.
CREATE OR REPLACE FUNCTION public.crear_avistamiento(p_tipo text, p_a1 text, p_a2 text, p_nombre text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_telefono text DEFAULT NULL::text, p_b4 text DEFAULT NULL::text, p_c1 date DEFAULT NULL::date, p_c2 time without time zone DEFAULT NULL::time without time zone, p_c3 text DEFAULT NULL::text, p_c4p text DEFAULT NULL::text, p_c4d text DEFAULT NULL::text, p_c4c text DEFAULT NULL::text, p_c4dir text DEFAULT NULL::text, p_c5la numeric DEFAULT NULL::numeric, p_c5lo numeric DEFAULT NULL::numeric, p_lat numeric DEFAULT NULL::numeric, p_lon numeric DEFAULT NULL::numeric, p_d1 text[] DEFAULT '{}'::text[], p_d2 text[] DEFAULT '{}'::text[], p_d3 text DEFAULT NULL::text, p_d4 text[] DEFAULT '{}'::text[], p_d5 text DEFAULT NULL::text, p_d5d text DEFAULT NULL::text, p_e1 text DEFAULT NULL::text, p_e2 text DEFAULT NULL::text, p_e3 text DEFAULT NULL::text, p_f1 text DEFAULT NULL::text, p_f3 text DEFAULT NULL::text, p_descripcion text DEFAULT NULL::text, p_extra text DEFAULT NULL::text, p_i1 boolean DEFAULT false, p_i2 boolean DEFAULT false, p_i3 boolean DEFAULT false, p_i4 boolean DEFAULT false, p_j1 text DEFAULT 'anonimo'::text, p_anonimo boolean DEFAULT true, p_meta_navegador text DEFAULT NULL::text, p_meta_so text DEFAULT NULL::text, p_meta_dispositivo text DEFAULT NULL::text, p_meta_user_agent text DEFAULT NULL::text, p_meta_idioma text DEFAULT NULL::text, p_meta_pantalla text DEFAULT NULL::text, p_meta_zona_horaria text DEFAULT NULL::text, p_captcha_token text DEFAULT NULL::text)
 RETURNS TABLE(id text, created_at timestamp with time zone, estado text, ce text, ie text, publicado boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  new_id text;
  client_ip text;
  client_ip_truncada text;
  captcha_ok boolean;
  recent_count int;
begin
  captcha_ok := public.verificar_captcha(p_captcha_token);
  if not captcha_ok then
    raise exception 'Verificacion de seguridad fallida.';
  end if;

  client_ip := null; -- La IP del navegador se limita y registra desde la Edge Function.
  client_ip_truncada := case
    when client_ip is not null and client_ip ~ '^\d+\.\d+\.\d+\.\d+'
    then regexp_replace(client_ip, '^(\d+\.\d+\.\d+)\.\d+.*$', '\1.0')
    else null
  end;

  select count(*) into recent_count
  from public.avistamientos
  where meta_ip = client_ip_truncada
    and public.avistamientos.created_at > now() - interval '1 hour'
    and client_ip_truncada is not null;

  if recent_count >= 10 then
    raise exception 'Limite de reportes alcanzado. Intenta en una hora.';
  end if;

  insert into public.avistamientos
    (tipo,"A1","A2",nombre,email,telefono,"B4",
     "C1","C2","C3","C4p","C4d","C4c","C4dir","C5la","C5lo",lat,lon,
     "D1","D2","D3","D4","D5","D5d",
     "E1","E2","E3","F1","F3",
     descripcion,extra,
     "I1","I2","I3","I4","J1",anonimo,
     meta_ip,meta_navegador,meta_so,meta_dispositivo,meta_user_agent,
     meta_idioma,meta_pantalla,meta_zona_horaria)
  values
    (p_tipo,p_a1,p_a2,p_nombre,p_email,p_telefono,p_b4,
     p_c1,p_c2,p_c3,p_c4p,p_c4d,p_c4c,p_c4dir,p_c5la,p_c5lo,p_lat,p_lon,
     p_d1,p_d2,p_d3,p_d4,p_d5,p_d5d,
     p_e1,p_e2,p_e3,p_f1,p_f3,
     p_descripcion,p_extra,
     p_i1,p_i2,p_i3,p_i4,p_j1,p_anonimo,
     client_ip_truncada,p_meta_navegador,p_meta_so,p_meta_dispositivo,p_meta_user_agent,
     p_meta_idioma,p_meta_pantalla,p_meta_zona_horaria)
  returning avistamientos.id into new_id;

  return query
    select
      a.id,
      a.created_at,
      a.estado,
      a.ce,
      a.ie,
      a.publicado
    from public.avistamientos a
    where a.id = new_id;
end;
$function$
;
