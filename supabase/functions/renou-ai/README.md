# RENOU AI — procesamiento asíncrono aislado

Esta implementación está en la rama `feature/renou-ai-isolated`, derivada de `main`. No modifica la recepción de denuncias ni la web pública.

## Componentes

- `renou-ai-jobs`: crea trabajos y permite consultar estado mediante token aleatorio. En trabajos de investigación también exige la misma sesión investigadora propietaria.
- `renou-ai-worker`: procesa una página por invocación, con autenticación propia mediante `RENOU_AI_WORKER_SECRET`.
- `renou_ai_jobs`: estado durable, snapshot, cursor, intentos, progreso y síntesis acumulada.
- `renou_ai_job_batches`: identificadores de casos y síntesis de cada página.
- `renou_ai_job_geo_points`: coordenadas del fenómeno por trabajo, conservadas en texto original y numéricas para cálculo; RLS habilitada y acceso solo de `service_role`.
- `renou_ai_add_geo_points`: agrega puntos de forma idempotente y calcula pares Haversine entre páginas, con grilla espacial e índice.
- `renou_ai_commit_batch`: confirma en una transacción la síntesis, el cursor y el avance del trabajo.

## Secuencia de trabajo

1. La API valida consulta, sesión, alcance, configuración y límite horario.
2. Fija `snapshot_until_id` y `snapshot_created_at` al crear el trabajo, para excluir altas posteriores.
3. Genera un token aleatorio para el usuario; en la base solo queda su hash SHA-256.
4. El worker reclama un trabajo mediante lease atómico y token único; un proceso antiguo no puede confirmar ni liberar el lease de otro worker. El proveedor, modelo, temperatura, tokens máximos e instrucciones quedan congelados en cada trabajo para evitar mezclas si cambia la configuración durante el análisis.
5. Lee hasta 10 expedientes, sin saltos de cursor y sin pasar el ID máximo del snapshot.
6. Agrega sus coordenadas al acumulador geoespacial global. La operación es idempotente ante reintentos.
7. Gemini actualiza una síntesis acumulada con los casos del lote y las métricas geoespaciales globales.
8. Una función SQL confirma el lote, IDs, tokens, cursor y estado. El trabajo solo queda completado al guardar la última página.

Los casos no se truncarán para que quepan en un contexto. Se procesan en páginas sucesivas. La dirección y descripción del avistamiento son datos del fenómeno y se conservan. Las coordenadas GPS originales se almacenan como texto y no se redondean.

## Ejecución periódica

`.github/workflows/renou-ai-worker.yml` está preparado para invocar el worker cada cinco minutos, tres veces por ejecución. Para activarlo después de aprobar y fusionar el PR se necesitan los secretos de GitHub Actions:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `RENOU_AI_WORKER_SECRET` (mismo valor también configurado como secreto de la función Edge en Supabase)

Y el secreto `GEMINI_API_KEY` en Supabase Edge Functions. Ninguno se configura desde esta rama. La programación no funciona hasta que el workflow esté en la rama predeterminada y existan los secretos.

## Migraciones

Aplicación manual, solo después de revisar y aprobar:

1. `sql/renou_ai_keyset_pagination.sql`
2. `sql/renou_ai_rate_limit.sql`
3. `sql/renou_ai_usage_telemetry.sql`
4. `sql/renou_ai_jobs.sql`

Verificación: `sql/renou_ai_verify_setup.sql`.

No se aplicaron migraciones, no se creó ninguna cola ni se desplegó ninguna función.

## Integración con la interfaz

- El endpoint síncrono heredado `/renou-ai` conserva su límite de contexto de 900.000 bytes y no debe utilizarse para historiales extensos.
- La nueva interfaz debe crear trabajos en `/renou-ai-jobs` con `action=create`, conservar el token de acceso devuelto y consultar `action=status` hasta completar.
- `index.html` incluye un panel de consulta dentro de la pestaña RENOU AI del administrador. Crea el trabajo y consulta su progreso mediante `/renou-ai-jobs`.
- El token de seguimiento se conserva solo en memoria del navegador, no en localStorage. Si se recarga la página, el trabajo sigue en el servidor pero se pierde la credencial de seguimiento.
- No se creó todavía una interfaz pública de chat; el panel actual es administrativo.

## Límites de seguridad y operación

- Los flags `enabled_public` y `enabled_research` deben permanecer desactivados hasta la aprobación.
- La API de trabajos no entrega datos de expedientes; devuelve solo el progreso y, al finalizar, la síntesis.
- Los tokens de acceso a trabajos públicos se muestran una sola vez y se almacenan solo como hash.
- Los resultados caducan a los treinta días; el worker depura hasta 100 trabajos vencidos en cada ejecución.
- Los fallos de proveedor se reintentan con un máximo de cinco intentos.
- La tabla de telemetría no almacena preguntas, respuestas ni expedientes.
- No se despliega ni fusiona automáticamente.


## Secretos y activación del worker

- Supabase Edge Functions necesita `GEMINI_API_KEY` y `RENOU_AI_WORKER_SECRET`.
- GitHub Actions necesita `SUPABASE_URL`, `SUPABASE_ANON_KEY` y el mismo valor de `RENOU_AI_WORKER_SECRET`.
- Si falta la clave Gemini o el secreto del worker en Supabase, la API no crea trabajos pendientes.
- Si faltan secretos de GitHub Actions, el scheduler omite la llamada sin procesar trabajos.
- La API solo acepta nuevos trabajos si el worker informó actividad en los últimos 15 minutos; si el scheduler está detenido, no deja trabajos en cola sin procesar.


## Pruebas de integración SQL

El workflow de CI levanta PostgreSQL 16 temporal y aplica las cuatro migraciones sobre un esquema fixture que replica las columnas relevantes de `avistamientos`. El smoke test verifica:

- Paginación completa en páginas de 10: 25 casos publicados y 26 para un investigador activo, incluido uno no publicado.
- Agregación geográfica entre páginas, distancias Haversine e idempotencia de reintentos.
- Conservación literal de la precisión GPS original.
- Confirmación transaccional de lote y rechazo de un lease token obsoleto.
- Límites horarios y limpieza de trabajos vencidos.
- RLS y privilegios esperados para tablas y RPC.

Esta validación es aislada y no aplica cambios a Supabase productivo. La revisión final de diferencias de esquema/permisos de Supabase y la autorización de despliegue siguen pendientes.
