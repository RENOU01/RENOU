-- SQL smoke tests: pagination beyond 22 records, researcher scope,
-- exact GPS text, cross-page geospatial aggregation, idempotency and lease fencing.
set role service_role;

do $test$
declare
  v_page jsonb;
  v_cursor text;
  v_next text;
  v_total integer;
  v_has_more boolean;
  v_job_id uuid;
  v_expired_job_id uuid;
  v_old_lease uuid := gen_random_uuid();
  v_new_lease uuid;
  v_geo jsonb;
  v_lat_text text;
  v_rate jsonb;
  v_deleted integer;
begin
  -- Public scope traverses all 25 published records, in pages of 10.
  v_cursor := null;
  v_total := 0;
  loop
    v_page := public.renou_ai_get_cases_page(
      null, 10, v_cursor, 'RENOU-TEST-000026', now() + interval '1 minute'
    );
    v_total := v_total + jsonb_array_length(v_page->'cases');
    v_has_more := (v_page->>'has_more')::boolean;
    exit when not v_has_more;
    v_next := v_page->>'next_id';
    if v_next is null or v_next = v_cursor then
      raise exception 'Public pagination returned a missing or stalled cursor';
    end if;
    v_cursor := v_next;
  end loop;
  if v_total <> 25 then
    raise exception 'Expected 25 published cases, received %', v_total;
  end if;

  -- An active investigator can traverse the unpublished 26th record too.
  v_cursor := null;
  v_total := 0;
  loop
    v_page := public.renou_ai_get_cases_page(
      '00000000-0000-0000-0000-000000000001',
      10, v_cursor, 'RENOU-TEST-000026', now() + interval '1 minute'
    );
    v_total := v_total + jsonb_array_length(v_page->'cases');
    v_has_more := (v_page->>'has_more')::boolean;
    exit when not v_has_more;
    v_next := v_page->>'next_id';
    if v_next is null or v_next = v_cursor then
      raise exception 'Research pagination returned a missing or stalled cursor';
    end if;
    v_cursor := v_next;
  end loop;
  if v_total <> 26 then
    raise exception 'Expected 26 researcher cases, received %', v_total;
  end if;

  -- Persistent rate limit: first request allowed, second denied at limit 1.
  v_rate := public.renou_ai_consume_rate_limit(repeat('b', 64), 1);
  if (v_rate->>'allowed')::boolean is not true then
    raise exception 'First rate-limited request should be allowed';
  end if;
  v_rate := public.renou_ai_consume_rate_limit(repeat('b', 64), 1);
  if (v_rate->>'allowed')::boolean is not false then
    raise exception 'Second rate-limited request should be denied';
  end if;

  -- Worker heartbeat enables job creation only while scheduler calls are recent.
  perform public.renou_ai_record_worker_heartbeat('online');
  if not exists (
    select 1 from public.renou_ai_worker_heartbeat
    where id is true and last_seen > now() - interval '1 minute'
  ) then
    raise exception 'Worker heartbeat was not recorded';
  end if;

  -- Create one leased job for geospatial and commit tests.
  insert into public.renou_ai_jobs(
    scope, owner_user_id, access_token_hash, question,
    provider, model, max_output_tokens, temperature, system_prompt,
    status, snapshot_until_id, snapshot_created_at, lease_until, lease_token
  ) values (
    'public', null, repeat('a', 64), 'Prueba de proximidad geográfica',
    'gemini', 'gemini-2.5-flash', 1200, 0.2, 'Analiza datos de prueba.',
    'processing', 'RENOU-TEST-000026', now() + interval '1 minute',
    now() + interval '5 minutes', v_old_lease
  )
  returning id into v_job_id;

  perform public.renou_ai_add_geo_points(
    v_job_id, v_old_lease,
    '[{"id":"case-a","latitud":"-34.900000000000001","longitud":"-56.100000000000001","fecha":"2026-01-01"}]'::jsonb
  );

  v_geo := public.renou_ai_add_geo_points(
    v_job_id, v_old_lease,
    '[
      {"id":"case-b","latitud":"-34.900100000000001","longitud":"-56.100100000000001","fecha":"2026-01-02"},
      {"id":"case-c","latitud":null,"longitud":null,"fecha":"2026-01-03"}
    ]'::jsonb
  );

  if (v_geo->>'total_casos_con_coordenadas')::integer <> 2
     or (v_geo->>'total_casos_sin_coordenadas')::integer <> 1
     or (v_geo->>'pares_a_menos_de_1_km')::bigint <> 1 then
    raise exception 'Cross-page geospatial aggregation returned unexpected metrics: %', v_geo;
  end if;

  -- Replaying the same page must not double-count cases or nearby pairs.
  v_geo := public.renou_ai_add_geo_points(
    v_job_id, v_old_lease,
    '[
      {"id":"case-b","latitud":"-34.900100000000001","longitud":"-56.100100000000001","fecha":"2026-01-02"},
      {"id":"case-c","latitud":null,"longitud":null,"fecha":"2026-01-03"}
    ]'::jsonb
  );
  if (v_geo->>'total_casos_con_coordenadas')::integer <> 2
     or (v_geo->>'total_casos_sin_coordenadas')::integer <> 1
     or (v_geo->>'pares_a_menos_de_1_km')::bigint <> 1 then
    raise exception 'Geospatial replay was not idempotent: %', v_geo;
  end if;

  select lat_text into v_lat_text
  from public.renou_ai_job_geo_points
  where job_id = v_job_id and case_id = 'case-a';
  if v_lat_text <> '-34.900000000000001' then
    raise exception 'Original GPS decimal text was altered: %', v_lat_text;
  end if;

  -- Database-level guards reject duplicate IDs and a cursor not matching the last case.
  begin
    perform public.renou_ai_commit_batch(
      v_job_id, v_old_lease, null, 'case-a', true,
      array['case-a','case-a'], 'Lote duplicado', 1, 1, 2, 10
    );
    raise exception 'Duplicate case IDs were incorrectly accepted';
  exception
    when sqlstate '22023' then
      null;
  end;

  begin
    perform public.renou_ai_commit_batch(
      v_job_id, v_old_lease, null, 'case-b', true,
      array['case-a','case-b','case-c'], 'Cursor incorrecto', 1, 1, 2, 10
    );
    raise exception 'A cursor not matching the last case was incorrectly accepted';
  exception
    when sqlstate '22023' then
      null;
  end;

  perform public.renou_ai_commit_batch(
    v_job_id, v_old_lease, null, 'case-c', true,
    array['case-a','case-b','case-c'],
    'Síntesis parcial de prueba', 12, 5, 17, 250
  );

  if not exists (
    select 1 from public.renou_ai_jobs
    where id = v_job_id and status = 'queued'
      and cursor_after_id = 'case-c' and cases_scanned = 3
  ) then
    raise exception 'Batch commit did not advance job state atomically';
  end if;

  select lease_token into v_new_lease
  from public.renou_ai_claim_job(v_job_id, 90);
  if v_new_lease is null or v_new_lease = v_old_lease then
    raise exception 'Claim did not issue a fresh lease token';
  end if;

  -- A stale worker cannot commit using the previous lease token.
  begin
    perform public.renou_ai_commit_batch(
      v_job_id, v_old_lease, 'case-c', 'case-c', false,
      array['case-c'], 'Stale worker must not commit', 1, 1, 2, 10
    );
    raise exception 'Stale lease token was incorrectly accepted';
  exception
    when sqlstate '40001' then
      null;
  end;

  -- Expired jobs are deleted in bounded batches.
  insert into public.renou_ai_jobs(
    scope, owner_user_id, access_token_hash, question,
    provider, model, max_output_tokens, temperature, system_prompt,
    snapshot_until_id, expires_at
  ) values (
    'public', null, repeat('c', 64), 'Trabajo vencido',
    'gemini', 'gemini-2.5-flash', 1200, 0.2, '',
    'RENOU-TEST-000026', now() - interval '1 minute'
  )
  returning id into v_expired_job_id;

  v_deleted := public.renou_ai_cleanup_expired_jobs(10);
  if v_deleted < 1 or exists (select 1 from public.renou_ai_jobs where id = v_expired_job_id) then
    raise exception 'Expired job cleanup failed';
  end if;
end;
$test$;

reset role;
