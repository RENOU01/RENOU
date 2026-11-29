# RENOU AI — Edge Function (fase de pruebas)

## Protección de datos

- RENOU AI no consulta `avistamientos_audip`; esa vista contiene datos de contacto y metadatos internos.
- El acceso directo a `avistamientos_audip` está revocado para `anon` y `authenticated`. El respaldo integral la exporta mediante `admin_exportar_avistamientos_audip`, RPC que valida que el usuario sea administrador activo y pagina los registros.
- La tabla `investigadores` ya no concede SELECT de tabla a `anon`: el equipo público conserva solo acceso por columnas a nombre, rol, grupo, email de contacto público, foto, orden y estado activo. Teléfono, `es_admin`, UUID y fecha de creación no están disponibles para visitantes.
- La vista `investigadores_publicos` ofrece únicamente esos campos de perfil activo para la web pública y las listas de asignación. En la tabla privada, cada investigador autenticado ve su propio perfil; los administradores activos pueden consultar todos los perfiles.
- Las sobrecargas antiguas de `crear_avistamiento` que no reciben token CAPTCHA quedaron sin EXECUTE. También se retiró la ejecución anónima de RPC administrativas, de registro de actividad y de `verificar_captcha`.
- Las RPC de administración de investigadores ahora exigen un administrador activo. La carga pública de medios solo acepta URLs del bucket `renou-media` asociadas al caso no publicado y creado en las últimas 24 horas; los metadatos IP también quedan limitados a casos recientes no publicados.
- Lee casos exclusivamente mediante `renou_ai_get_cases_page`, con una lista fija de campos.
- La proyección ampliada incluye estado, fecha de creación, anonimato, campos D1-D5, E1-E3, F1-F3, I1-I4, J1, dirección del avistamiento, descripción, enlace de video y cantidad de adjuntos. No expone URLs de Storage.
- Público: casos publicados.
- Investigador: publicados y no publicados, tras validar JWT y cuenta activa.
- Nunca acepta `user_id`, rol, alcance ni permisos desde el cuerpo de la petición.
- No devuelve expedientes al navegador; devuelve únicamente respuesta y contadores.
- La RPC no selecciona nombres, correos, teléfonos, identidad del denunciante, observaciones internas ni metadatos del dispositivo. Incluye `C4dir` (dirección del avistamiento), `descripcion`, `D5d` (detalle de sonido), `extra` (comentarios adicionales) y las respuestas de observación, porque describen el fenómeno y su ubicación, no el domicilio del denunciante. Los textos aportados en el formulario siguen considerándose no confiables.
- La clave Gemini se obtiene de `GEMINI_API_KEY`, como secreto de Supabase.
- Antes de enviar a Gemini, los textos de ubicación, dirección del avistamiento, descripción, detalle de sonido y comentarios pasan por normalización y filtros de contacto explícito. Se conservan números de calle, rutas, padrones y referencias geográficas; no se eliminan números aislados por parecer teléfonos. Es una defensa adicional, no una garantía de anonimización.

## Precisión geográfica y alcance de datos

- `latitud` y `longitud` se entregan directamente desde columnas `numeric`, sin `round()`, truncamiento ni conversión. Se conserva el valor decimal exacto almacenado en PostgreSQL; los registros actuales muestran hasta seis decimales, pero no se fuerza esa cantidad.
- La dirección `C4dir` y `descripcion` corresponden al avistamiento y se incluyen para el análisis del fenómeno. No deben confundirse con domicilio ni datos de contacto del denunciante.

## Historial extenso y procesamiento por lotes

- `batches.ts` incorpora una utilidad para dividir expedientes completos por tamaño UTF-8 serializado, preservando orden, contenido y unicidad; nunca trunca un expediente y falla expresamente si uno solo supera el máximo indicado.
- `batches_test.ts` cubre orden, ausencia de duplicados, límite de bytes, historial vacío y rechazo de expedientes demasiado grandes.
- **Pendiente:** esta utilidad todavía no está conectada al flujo de Gemini. La Edge Function actual sigue construyendo un único contexto completo y rechaza el análisis si supera `MAX_CASE_CONTEXT_BYTES` (900.000 bytes) o el tiempo máximo de recorrido. Por tanto, todavía no procesa historiales superiores a ese límite. La integración deberá analizar todos los lotes, reunir resultados intermedios y sintetizarlos sin omitir casos.

## Bloqueo de CAPTCHA

La recepción pública se migró en el código a `renou-submit-case`: valida hCaptcha con un POST `application/x-www-form-urlencoded` a `https://api.hcaptcha.com/siteverify` y solo continúa cuando `success=true`. La función usa `SUPABASE_SERVICE_ROLE_KEY` solo en servidor para llamar a la RPC. La migración SQL final revoca el acceso directo a `crear_avistamiento` y hace que `verificar_captcha` solo acepte llamadas internas de `service_role`.

Antes de activar: rotar la clave secreta hCaptcha actual y configurar `HCAPTCHA_SECRET` y `HCAPTCHA_SITEKEY` como secretos de Edge Function. No poner la clave secreta en el frontend, Git ni SQL. La recepción pública fallará de forma cerrada hasta configurar esos secretos y desplegar la función.

```bash
supabase secrets set HCAPTCHA_SECRET='<secreto nuevo>' HCAPTCHA_SITEKEY='<sitekey público>'
```

## Requisitos previos

1. Ejecutar `sql/renou_ai_keyset_pagination.sql`.
2. Ejecutar `sql/renou_ai_admin_backup_access.sql` para restringir la vista interna y conservar el respaldo administrativo.
3. Ejecutar `sql/renou_ai_public_data_permissions.sql` para aplicar los permisos de columnas públicas de investigadores.
4. Ejecutar `sql/renou_ai_investigator_access.sql` para separar perfiles privados de la proyección pública.
5. Ejecutar `sql/renou_storage_upload_policy.sql` para restringir cargas y borrados de medios.
6. Ejecutar `sql/renou_ai_revoke_legacy_tables.sql` para cerrar tres tablas heredadas vacías y no usadas por la web.
7. Ejecutar `sql/renou_ai_rate_limit.sql`.
8. Configurar `HCAPTCHA_SECRET` y `HCAPTCHA_SITEKEY` como secretos del servidor; rotar primero la clave secreta existente.
9. Desplegar `renou-submit-case` y probar tokens válidos, inválidos, vencidos y reutilizados.
10. Ejecutar `sql/renou_ai_harden_public_rpcs.sql` después de desplegar la función, para que el navegador ya no pueda llamar directamente a `crear_avistamiento`.
11. Confirmar permisos y que el respaldo administrativo siga funcionando.
12. Mantener `enabled_public=false` y `enabled_research=false`.
13. Configurar `GEMINI_API_KEY` y desplegar `renou-ai` solo cuando corresponda.

## Despliegue futuro

`supabase/config.toml` establece `verify_jwt=false` para permitir visitantes públicos sin sesión. La Edge Function valida internamente cualquier Bearer token y determina el alcance en el servidor. CORS no sustituye autenticación ni control de acceso.

Cuando se autorice el despliegue, desde la raíz del repositorio y con Supabase CLI vinculado al proyecto correcto:

```bash
supabase functions deploy renou-submit-case
supabase functions deploy renou-ai
supabase secrets set GEMINI_API_KEY='<clave Gemini>'
```

## Historial completo y límites de esta fase

La RPC usa paginación por cursor sobre el identificador único del caso, sin OFFSET ni techo fijo de filas. La Edge Function recorre todas las páginas y prepara los expedientes completos para Gemini, además de agregaciones por año, tipo y proximidad geográfica. No selecciona únicamente los casos que coinciden con palabras de la consulta.

Si no puede completar el recorrido dentro del tiempo máximo preventivo, devuelve un error y no genera una respuesta parcial. Aunque la paginación no tiene techo por cantidad de filas, el tiempo de ejecución de Edge Functions sí impone un límite práctico. Antes de habilitarla con un historial grande, se debe medir la duración real y, si es necesario, trasladar búsqueda y agregaciones a PostgreSQL para evitar descargar todos los registros en cada consulta.

La llamada al proveedor Gemini tiene un tiempo máximo de 20 segundos, incluida la lectura de su respuesta. La configuración se valida antes de consumir la cuota: temperatura entre 0 y 1, salida entre 128 y 4096 tokens, y límites horarios dentro de rangos preventivos. El cuerpo de la solicitud entrante se limita a 8 KiB medidos en bytes.

La función de control horario depura como máximo 500 registros vencidos por consulta, usando un índice por `updated_at`, para evitar un borrado masivo en cada petición.

El límite público usa únicamente `cf-connecting-ip`, encabezado que la plataforma Supabase establece para las solicitudes; si no está presente, utiliza un único grupo compartido. No se confía en `x-real-ip`. La documentación de Supabase identifica `cf-connecting-ip` como encabezado establecido por la plataforma. CORS no evita llamadas desde clientes no navegador y no es una defensa contra abuso.

La consulta envía a Gemini todos los expedientes del alcance autorizado, dentro de un límite preventivo de 900 KB de contexto. Si el conjunto supera ese tamaño, la función rechaza la solicitud y no envía una muestra parcial. Para historiales mayores se requiere procesamiento por lotes con síntesis acumulativa o agregaciones en PostgreSQL; no se debe afirmar que el modelo analizó el historial completo cuando el límite impide hacerlo.

## Telemetría de consumo y latencia

La rama incorpora `usage.ts` y `usage_test.ts` para registrar las métricas que Gemini devuelve en `usageMetadata`:
- Tokens de entrada (`prompt_tokens`).
- Tokens de salida (`candidate_tokens`).
- Tokens de razonamiento (`thoughts_tokens`), cuando el proveedor los informa.
- Tokens de caché (`cached_tokens`), cuando el proveedor los informa.
- Tokens totales (`total_tokens`).
- Duración total de la solicitud y latencia exclusiva del proveedor.
- Modelo, alcance, estado HTTP, resultado, cantidad de casos, páginas recorridas y bytes del contexto.

La migración `sql/renou_ai_usage_telemetry.sql` crea `renou_ai_usage_events`. La tabla no almacena preguntas, respuestas, expedientes, coordenadas, direcciones, IP, nombres, emails ni identificadores de usuario. RLS está habilitado y los permisos de tabla se restringen a `service_role` para inserción.

Los contadores ausentes o inválidos se registran como NULL; nunca se estiman. La telemetría es best-effort: si falla la escritura, no debe interrumpir la respuesta del modelo. La latencia total incluye recorrido del historial y llamada al proveedor; la latencia del proveedor se mide por separado.

**La migración no está aplicada en producción.** Hasta aplicarla, la tabla no existe y los registros no quedarán persistidos. RENOU AI sigue sin desplegarse y ambos indicadores de activación permanecen desactivados. No hay consumo Gemini que informar. El costo monetario deberá calcularse posteriormente usando la tarifa vigente del modelo y los tokens reales; no se inventan precios ni se estiman tokens.

## Estado

- `renou-submit-case` está desplegada en Supabase, versión 1, estado ACTIVE. `verify_jwt=false` porque el endpoint valida hCaptcha por sí mismo.
- La función necesita `HCAPTCHA_SECRET`, `HCAPTCHA_SITEKEY` y las variables Supabase del servidor. No se pudo verificar desde la integración si los secretos hCaptcha están configurados. Si faltan, la función devuelve 503 y no guarda reportes.
- `renou-ai` todavía no está desplegada ni se activó Gemini.
- `enabled_public=false` y `enabled_research=false`.
- La migración `renou_ai_harden_public_rpcs.sql` fue probada dentro de una transacción y revertida. Por tanto, la RPC directa `crear_avistamiento` sigue ejecutable por `anon` hasta aplicar esa migración después de confirmar el envío real mediante la Edge Function.
- PR abierto en borrador; no fusionado.


## Análisis geoespacial y precisión de coordenadas

- La RPC entrega latitud, longitud y las coordenadas reportadas `C5la`/`C5lo` como valores numéricos originales, sin redondeo ni truncamiento.
- La Edge Function conserva esos valores y ejecuta el análisis de proximidad sobre todos los casos autorizados recorridos, además de incluir los expedientes completos en el contexto cuando el tamaño preventivo lo permite.
- El módulo geoespacial calcula distancias Haversine y cuenta pares a menos de 1, 5, 10 y 25 km. Las distancias derivadas se expresan con hasta seis decimales de kilómetro; las coordenadas de entrada no se redondean. Incluye una muestra de hasta 12 pares más cercanos dentro de 5 km, con identificadores RENOU y fechas disponibles.
- Los pares son coincidencias de proximidad entre ubicaciones de incidentes; no prueban causalidad ni deben utilizarse para identificar denunciantes, testigos o investigadores.
- Los casos sin coordenadas y las coordenadas fuera de rango se contabilizan por separado.
- El cálculo se ejecuta en memoria durante el recorrido paginado. Antes de habilitar el servicio con un historial grande, se debe medir consumo de memoria y duración; si el volumen lo exige, trasladar los agregados geoespaciales a PostgreSQL sin cambiar el alcance de acceso.

La migración SQL que restringe la RPC a `service_role` está preparada en esta rama, pero todavía no se aplicó en producción. La comprobación directa confirmó que `anon` aún puede ejecutarla hasta completar la transición del formulario.


## Correcciones de seguridad verificadas en producción (29-11-2026)

- Las vistas `avistamientos_publicos` e `investigadores_publicos` ahora usan `security_invoker=true`.
- Los roles `anon` y `authenticated` consultan 22 casos publicados y 8 perfiles activos mediante RLS; las pruebas por rol dieron resultado correcto.
- El advisor dejó de informar vistas SECURITY DEFINER.
- El predicado del bucket `renou-media` se movió de `public` a `private`; la política Storage sigue operativa y la función ya no se publica como RPC.
- Migraciones aplicadas: `sql/renou_views_security_invoker.sql` y `sql/renou_storage_private_helper.sql`.
- La migración de cierre directo de `crear_avistamiento` continúa pendiente hasta confirmar que hCaptcha está configurado y que el nuevo formulario registra casos reales.

- La operación destructiva `admin_vaciar_bd` conserva la restricción de cuenta raíz y ahora exige además que esa cuenta siga activa y sea administradora. Cambio aplicado y verificado; el rol `anon` no puede ejecutarla.
- Migración aplicada: `sql/renou_admin_root_active_check.sql`.


## Restauración integral de backup — ajuste verificado
- La restauración ahora omite solo las vistas derivadas `avistamientos_publicos` y `avistamientos_audip`.
- Reingresa `avistamientos` mediante RPC administrativa, e `investigadores`, `agrupaciones` y `actividad_log` mediante `admin_restaurar_backup_registro`.
- La RPC solo permite esos tres nombres de tabla, valida administrador activo y no permite escritura genérica sobre otras tablas.
- Los registros de actividad son append-only: IDs ya existentes se omiten; al finalizar se sincronizan las secuencias de `agrupaciones` y `actividad_log`.
- Se probaron las tres rutas con una sesión de administrador dentro de transacción: perfil y agrupación se actualizaron en la prueba; el registro de actividad existente fue reconocido como duplicado. La transacción se revirtió.
- Una identidad no administradora fue rechazada. No se alteraron datos reales en esas pruebas.
- Las cuentas Auth no se recrean desde el backup de tablas: un perfil de investigador solo puede restaurarse si su usuario de Supabase Auth sigue existiendo.
- La restauración de archivos binarios de Storage sigue siendo independiente; el JSON mantiene las URLs, no los binarios.
- Migración aplicada: `sql/renou_admin_restore_support.sql`.


## GPS: precisión decimal sin escala fija — 29/11/2026
- PostgreSQL tenía `numeric(9,6)` en `lat`, `lon`, `C5la` y `C5lo`: eso limitaba los datos a seis decimales.
- Apliqué `sql/renou_gps_unlimited_precision.sql`: las cuatro columnas ahora son `numeric` sin precisión/escala fija.
- La migración recrea las vistas dependientes en la misma transacción. `avistamientos_publicos` mantiene su proyección pública y `security_invoker=true`; `avistamientos_audip` sigue sin permisos para anon/authenticated.
- Prueba transaccional con coordenadas de 18 decimales: PostgreSQL devolvió exactamente los cuatro valores; la transacción se revirtió.
- Verificación posterior: 22 casos permanecen en la tabla y los 22 siguen visibles en la vista pública. La consulta como rol `anon` devolvió los 22.
- Los registros históricos existentes tenían hasta seis decimales; no se inventó precisión adicional. La precisión nueva se conservará en futuros ingresos que la aporten.
- `geospatial.ts` ya no redondea las distancias Haversine a seis decimales. El test ahora falla si detecta ese redondeo.
- El filtro de consultas de RENOU AI ahora reconoce coordenadas decimales GPS largas como geografía pública, no como teléfonos. Prueba específica con latitud/longitud de 12 decimales aprobada.
- CI del commit `3238a93`: type check y todos los tests de privacidad, geoespacial y CAPTCHA aprobados.
- En el formulario web también eliminé el `.toFixed(6)` del GPS del navegador y cambié los campos a `step="any"`. El valor decimal original se envía como cadena al parámetro PostgreSQL `numeric`, evitando una conversión intermedia a `Number` antes del guardado.
- La RPC `renou_ai_get_cases_page` ahora entrega latitud, longitud y coordenadas GPS declaradas como cadenas decimales exactas, evitando que JSON/JavaScript las convierta a `Number` antes del contexto de Gemini. El analizador geoespacial convierte a double solo para Haversine, sin redondeo decimal explícito.
- Migración de paginación actualizada y aplicada. Prueba de extremo a extremo en transacción: 22/22 casos, 3 páginas, sin IDs repetidos y coordenadas de tipo texto. Transacción revertida.
- CI del commit `f3aea43`: type check y todas las pruebas aprobadas.


## Backup V4: validación y restauración integral
- Corregí el validador del backup: V4 exige las seis tablas incluidas en la exportación, no solo las tres vistas/casos principales.
- La validación acepta IDs de texto (casos/investigadores) e IDs enteros positivos (agrupaciones y actividad), detecta duplicados y contrasta `total_registros_todas_las_tablas` y los conteos por tabla.
- Se mantiene compatibilidad de estructura con backups V2/V3.
- La restauración omite las dos vistas derivadas y procesa las cuatro tablas base mediante RPCs administrativas.
- Añadí política de lectura para administradores activos sobre todas las agrupaciones, incluidas las inactivas; los visitantes siguen viendo solo agrupaciones activas.
- Migración aplicada: `sql/renou_admin_backup_groups.sql`. Prueba de exportación administrativa de casos ejecutada dentro de transacción y revertida.


## Continuidad del sitio publicado — hotfix 29/11/2026
- La rama `main` recibió un hotfix en `index.html` para usar `renou-submit-case` en el alta, guardar metadatos y asociar adjuntos mediante operaciones firmadas.
- Se eliminaron las llamadas directas del navegador a `crear_avistamiento`, `guardar_meta_ip` y `adjuntar_media`.
- El formulario publicado conserva los valores GPS originales y ya no usa `toFixed(6)`; los campos aceptan `step="any"`.
- Commit de `main`: `795fb662`. El workflow de GitHub Pages terminó correctamente (build y deploy exitosos, 29/11/2026).

## Protección de altas, metadatos y adjuntos — 29/11/2026
- La Edge Function `renou-submit-case` está desplegada en versión 2. Mantiene la validación hCaptcha en servidor y ahora ofrece operaciones firmadas para guardar metadatos con consentimiento y asociar adjuntos.
- El navegador dejó de llamar directamente a `guardar_meta_ip` y `adjuntar_media`. Ambos RPC quedaron ejecutables únicamente por `service_role`.
- El token HMAC queda vinculado al ID del expediente, vence a las 24 horas y se valida en servidor antes de aceptar metadatos o asociar adjuntos.
- La IP se toma del encabezado confiable `cf-connecting-ip` de la solicitud al Edge Function, no de un valor IP enviado por el navegador.
- Se revocó EXECUTE a anon y authenticated en todas las sobrecargas de `crear_avistamiento`; solo service_role conserva el alta que pasa por hCaptcha.
- Migración registrada: `renou_ai_harden_public_rpcs`. Se verificó que anon/authenticated no pueden ejecutar alta, guardar metadatos ni asociar adjuntos.
- Corregí un patrón de extensión de archivo en Storage que rechazaba nombres válidos con punto. Prueba transaccional: JPG/PDF válidos aceptados; archivo sin extensión y expediente inexistente rechazados. Migración registrada: `renou_storage_private_helper`.
- La tabla principal y la vista pública conservan los 22 casos.
- CI de los últimos commits: type check y suites aprobadas.
- Pendiente de verificación operativa: envío real con hCaptcha y carga de un adjunto desde el navegador. No se pudo comprobar desde las herramientas disponibles si los secretos `HCAPTCHA_SECRET` y `HCAPTCHA_SITEKEY` están configurados correctamente.
- Corregí el límite de adjuntos: el formulario permite 40 archivos y ahora la Edge Function/RPC admiten hasta 40 por caso, sin duplicados. Prueba transaccional: 40 aceptados, el 41 rechazado.
- Moví el límite de 10 reportes por hora desde `inet_client_addr()` (que identifica el pool de PostgREST y no al navegador) a la Edge Function, usando el encabezado confiable `cf-connecting-ip` y el limitador atómico de PostgreSQL. Prueba transaccional: 10 permitidos, el 11 bloqueado.
- La función SQL de alta dejó de contar la IP del pool como si fuera la del usuario; los metadatos con consentimiento se guardan por la operación firmada del Edge.
- Desplegué `renou-submit-case` versión 4 con límite horario de 10 reportes por IP confiable en Edge y asociación de hasta 40 adjuntos por caso. Las pruebas CI del commit `fea177b` finalizaron correctamente.
- La RPC de alta ya no utiliza `inet_client_addr()` para identificar denunciantes; esa dirección pertenece al pool de base de datos. La IP del visitante se obtiene del proxy de Edge y solo se guarda si se otorgó consentimiento.
- Verificación de la RPC de historial: 22/22 casos publicados en una consulta, con descripciones, direcciones del fenómeno y coordenadas GPS devueltas como texto decimal.


## Bloqueo detectado por smoke test hCaptcha — 29/11/2026
- El test de producción envió un token CAPTCHA deliberadamente inválido; no crea casos.
- La Edge Function respondió HTTP 503 `El servicio de recepción no está configurado`. La clave pública de Supabase y la URL están presentes en el sitio; el sitekey hCaptcha ahora tiene fallback al valor público del formulario.
- Falta el secreto privado `HCAPTCHA_SECRET` en los secretos de Edge Functions de Supabase. No se encontró en Vault ni existe un gestor de secretos disponible desde las herramientas conectadas.
- No se desactivó hCaptcha ni se abrió de nuevo la RPC pública para evitar recibir reportes sin verificación.
- El envío real de reportes queda bloqueado hasta agregar `HCAPTCHA_SECRET` en Supabase Dashboard → Edge Functions → Secrets. Después, el smoke test debe responder HTTP 403 al token falso (eso confirma que el secreto está presente y que el CAPTCHA se está verificando).
- La prueba automatizada no creó ningún expediente; la base conserva 22 casos.


## Verificaciones adicionales — 29/11/2026
- Prueba de extremo a extremo SQL (transacción revertida): la RPC `renou_ai_get_cases_page` devolvió exactamente latitud `-34.123456789123456789`, longitud `-56.987654321987654321`, ambas coordenadas reportadas y dirección `Ruta 8 km 42,5`.
- Lectura pública simulada con rol `anon`: 22 casos visibles y cero columnas personales o administrativas en `avistamientos_publicos`.
- Asegurado `registrar_actividad`: ahora exige usuario autenticado con ficha de investigador activa; anon no puede ejecutarla. Prueba negativa sin sesión rechazada.
- El resto de funciones administrativas revisadas exige administrador activo o investigador activo según la operación. No se revocaron permisos necesarios para panel y backup.
- CI del commit `dbce8f0`: type-check, privacidad, geoespacial, payload GPS y smoke test no creador finalizaron correctamente.
- El endpoint de recepción continúa en versión 5. Sigue pendiente cargar `HCAPTCHA_SECRET`; no se desactiva la verificación.


## Backup V4: corrección de exportación/restauración — 29/11/2026
- Detecté que el backup intentaba leer `avistamientos_audip` directamente, aunque esa vista está correctamente cerrada a usuarios autenticados. El sitio ahora usa `admin_exportar_avistamientos_audip`, que pagina y exige administrador activo. No se abrió el acceso a la vista privada.
- El restaurador ya no intenta hacer UPSERT sobre `avistamientos_publicos` ni `avistamientos_audip`, porque son vistas derivadas y no tablas base.
- La restauración V4 valida las seis tablas, reingresa `avistamientos` mediante su RPC administrativa y las tablas auxiliares `investigadores`, `agrupaciones` y `actividad_log` mediante `admin_restaurar_backup_registro`; luego sincroniza secuencias.
- Los binarios de Storage siguen incluidos en el archivo V4 con SHA-256, pero el restaurador web aún no los re-subió automáticamente; el aviso lo informa expresamente.
- Prueba de permisos: una sesión autenticada sin admin activo no puede usar la RPC de exportación privada.
- Hotfix V4 en `main`: la exportación privada usa `admin_exportar_avistamientos_audip`; el restaurador ya no escribe sobre vistas y restaura las cuatro tablas base mediante RPC administrativa. Los binarios de Storage siguen dentro del backup pero no se re-suben automáticamente.
- Prueba de paginación repetida con tamaño 10: recorrió 22/22 casos publicados en tres páginas, sin IDs duplicados ni cursor perdido.
- La auditoría de logs de las últimas 24 horas encontró solo pruebas sintéticas del endpoint de recepción (HTTP 503 por secreto hCaptcha ausente). La IA no está desplegada y ambos flags siguen desactivados; no hay llamadas de RENOU AI a Gemini registradas.
- Workflow `RENOU HTML syntax check`: extracción de scripts y `node --check` aprobados para `main`.


## Integridad de expedientes (revisión de esquema)

La RPC `renou_ai_get_cases_page` pagina sobre `avistamientos` con cursor estable por `id`. La revisión de esquema detectó que la proyección inicial omitía campos no personales del formulario (F2, I1-I4, J1, estado, anonimato y enlace de video). La migración de esta rama amplía la proyección para incluirlos y agrega el conteo de adjuntos sin exponer URLs de Storage. Se excluyen nombre, email, teléfono, IP, metadatos de dispositivo, investigador asignado y observaciones internas.
