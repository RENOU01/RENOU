# Historial de migraciones RENOU

Este directorio recupera los ocho scripts correspondientes a las migraciones históricas que ya figuran aplicadas en el proyecto Supabase remoto.

## Origen y criterio

- Las migraciones de noviembre 2026 se recuperaron de los scripts SQL del historial de ramas del propio repositorio y se cotejaron por nombre y funcionalidad con los registros remotos.
- Los archivos se guardan con las versiones originales de `supabase_migrations.schema_migrations`.
- No se ejecutan nuevamente en producción al incorporarlos al repositorio.
- Las migraciones de privacidad de investigadores de diciembre 2026 permanecen después de estas.

## Límite de recuperación

Esta recuperación no equivale todavía a un respaldo reproducible completo desde una base vacía. El esquema inicial de RENOU (tablas principales, vistas y configuración inicial) fue creado antes de estas migraciones y no está representado como una migración base completa. `sql/renou_ai_config.sql` y otros scripts de instalación son antecedentes útiles, pero no constituyen por sí solos un baseline integral.

Antes de usar `supabase db reset` o desplegar en un proyecto nuevo, hay que incorporar y validar una migración base obtenida del esquema real, sin datos de usuarios ni expedientes, y comprobar la cadena completa en un proyecto temporal.

## Verificación

Las versiones deben coincidir con `supabase migration list` en el proyecto remoto. Nunca marcar como aplicada una migración que no haya sido probada en una base de ensayo.
