# RENOU AI — rama aislada de desarrollo

Esta rama separa RENOU AI del conjunto de cambios históricos de `feature/renou-ai-edge-function`. Parte de `main` y contiene únicamente la Edge Function, módulos, pruebas y migraciones propias.

## Estado y seguridad

- No está desplegada.
- `enabled_public` y `enabled_research` deben permanecer en `false`.
- No se configura ni activa Gemini en esta rama.
- No se modifica producción ni se aplican migraciones automáticamente.
- La función valida JWT de investigadores en servidor; un JWT válido sin perfil activo conserva el alcance público.
- La RPC de expedientes solo es ejecutable por `service_role`.
- La proyección incluye datos públicos del fenómeno, dirección del avistamiento, descripción y coordenadas GPS sin redondear. Excluye nombre, email, teléfono, IP, metadatos del dispositivo y observaciones internas.
- La telemetría almacena métricas operativas y contadores reales informados por Gemini; no guarda preguntas, respuestas ni expedientes.
- El control de frecuencia guarda hashes de identidad, nunca direcciones IP sin procesar.

## Migraciones de esta rama

Aplicación manual y solo tras revisión/aprobación:

1. `sql/renou_ai_keyset_pagination.sql`
2. `sql/renou_ai_rate_limit.sql`
3. `sql/renou_ai_usage_telemetry.sql`

Verificación posterior: `sql/renou_ai_verify_setup.sql`.

Las migraciones crean la paginación por cursor, el control horario y la tabla privada de métricas. No deben aplicarse en producción hasta revisar dependencias, permisos y respaldo.

## Límites actuales

La paginación recorre todas las páginas del alcance autorizado. La función todavía prepara un único contexto completo y rechaza el análisis si supera 900.000 bytes o el tiempo preventivo de recorrido. `batches.ts` es una utilidad probada de partición sin pérdida, pero aún no está conectada al análisis por lotes. No afirmar que los historiales grandes están resueltos.

La utilidad de lotes no basta para superar el límite temporal de Edge Functions. Para historiales extensos será necesario un proceso asíncrono durable que procese todos los lotes, conserve estado y sintetice resultados sin omitir casos.

## Pruebas

El workflow ejecuta Deno type-check y pruebas unitarias de privacidad, geoespacial, telemetría y particionado. No llama a endpoints de producción y no crea casos RENOU.

## Requisitos de despliegue futuro

Solo tras autorización explícita:
- Aplicar y verificar las tres migraciones.
- Configurar `GEMINI_API_KEY` como secreto del servidor.
- Revisar límites y tarifa oficial del modelo seleccionado.
- Ejecutar pruebas de acceso público e investigador con datos de prueba.
- Mantener ambos indicadores desactivados hasta la aprobación final.
