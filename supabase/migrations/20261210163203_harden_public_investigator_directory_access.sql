-- RENOU: el directorio público se consulta exclusivamente mediante la vista limitada.
-- La tabla base no debe ser consultable por anon, ni siquiera por columnas individuales.
-- Los investigadores autenticados conservan únicamente el acceso RLS a su propio perfil;
-- administradores y coordinadores activos conservan el acceso completo autorizado.

begin;

drop policy if exists "Publico consulta directorio básico de investigadores activos"
  on public.investigadores;

revoke select on table public.investigadores from anon;
revoke select (id, nombre, rol, telefono, email_contacto, es_admin, activo, created_at, grupo, orden, foto_url)
  on table public.investigadores from anon;

create or replace view public.investigadores_publicos
with (security_barrier = true, security_invoker = false)
as
select
  nombre,
  rol,
  grupo,
  null::text as email_contacto,
  foto_url,
  orden,
  activo
from public.investigadores
where activo is true;

revoke all on table public.investigadores_publicos from anon, authenticated;
grant select on table public.investigadores_publicos to anon, authenticated;

commit;