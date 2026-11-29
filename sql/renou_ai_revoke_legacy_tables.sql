-- RENOU: tablas heredadas vacías y no utilizadas por el sitio actual.
-- Se conservan físicamente, pero no son accesibles desde roles públicos ni autenticados.
begin;
revoke all privileges on table public.activity_log, public.cases, public.investigators
  from public, anon, authenticated;
commit;
