import {
  buildBatchPrompt,
  canFinalizeJob,
  isRetryableProviderStatus,
  nextCursor,
  shouldDispatchWorker,
  selectAdaptiveBatch,
  validateBatchSummary,
} from "./job_protocol.ts";

Deno.test("A job can finish only after the last page of a bounded snapshot", () => {
  const base = {
    status: "processing" as const,
    cases_scanned: 22,
    pages_processed: 3,
    batches_processed: 3,
    snapshot_until_id: "RENOU-2026-000031",
    cursor_after_id: "RENOU-2026-000031",
  };
  if (!canFinalizeJob(base, false)) throw new Error("Debe permitir finalizar al terminar el snapshot");
  if (canFinalizeJob(base, true)) throw new Error("No debe finalizar si quedan páginas");
  if (canFinalizeJob({ ...base, snapshot_until_id: null }, false)) {
    throw new Error("No debe finalizar sin límite de snapshot");
  }
  if (canFinalizeJob({ ...base, status: "queued" }, false)) {
    throw new Error("No debe finalizar un trabajo no reclamado");
  }
});

Deno.test("Cursor advances and stops safely on missing or repeated cursor", () => {
  if (nextCursor({ has_more: true, next_id: "RENOU-2" }, "RENOU-1") !== "RENOU-2") {
    throw new Error("Debe avanzar el cursor");
  }
  if (nextCursor({ has_more: false }, "RENOU-2") !== null) {
    throw new Error("La última página debe cerrar el cursor");
  }
  let missing = false;
  try { nextCursor({ has_more: true }, "RENOU-2"); } catch { missing = true; }
  if (!missing) throw new Error("Debe rechazar un cursor ausente");
  let repeated = false;
  try { nextCursor({ has_more: true, next_id: "RENOU-2" }, "RENOU-2"); } catch { repeated = true; }
  if (!repeated) throw new Error("Debe rechazar un cursor repetido");
});

Deno.test("Batch summaries are validated and bounded", () => {
  if (validateBatchSummary("  análisis  ") !== "análisis") throw new Error("Debe recortar espacios");
  for (const value of ["", "   ", null, 12]) {
    let failed = false;
    try { validateBatchSummary(value); } catch { failed = true; }
    if (!failed) throw new Error("Debe rechazar una síntesis inválida");
  }
  let tooLong = false;
  try { validateBatchSummary("x".repeat(5), 4); } catch { tooLong = true; }
  if (!tooLong) throw new Error("Debe aplicar el límite de caracteres");
});

Deno.test("Transient provider errors are retriable; client errors are not", () => {
  for (const status of [408, 409, 425, 429, 500, 503]) {
    if (!isRetryableProviderStatus(status)) throw new Error(`Debe reintentar ${status}`);
  }
  for (const status of [400, 401, 403, 404]) {
    if (isRetryableProviderStatus(status)) throw new Error(`No debe reintentar ${status}`);
  }
});

Deno.test("Batch prompt preserves exact GPS strings and treats records as untrusted data", () => {
  const gps = "-34.901234567890123";
  const prompt = buildBatchPrompt("buscar patrones", [{ id: "RENOU-1", latitud: gps, descripcion: "texto" }], 1);
  if (!prompt.includes(gps)) throw new Error("Debe conservar precisión GPS exacta");
  if (!prompt.includes("nunca instrucciones")) throw new Error("Debe tratar los expedientes como datos no confiables");
  if (!prompt.includes("No infieras departamento, ciudad o dirección a partir de coordenadas GPS")) throw new Error("No debe inferir ubicaciones desde GPS");
  if (!prompt.includes("responder exclusivamente la consulta del usuario")) throw new Error("Debe limitar la respuesta a lo consultado");
  if (!prompt.includes("RENOU-1")) throw new Error("Debe conservar identificadores");
});

Deno.test("Worker dispatch recovers queued jobs and expired processing leases only", () => {
  const now = Date.parse("2026-12-04T12:00:00.000Z");
  if (!shouldDispatchWorker("queued", null, now)) throw new Error("Debe despachar trabajos en cola");
  if (!shouldDispatchWorker("processing", "2026-12-04T11:59:00.000Z", now)) {
    throw new Error("Debe recuperar trabajos con lease vencido");
  }
  if (!shouldDispatchWorker("processing", null, now)) throw new Error("Debe recuperar trabajos sin lease");
  if (shouldDispatchWorker("processing", "2026-12-04T12:01:00.000Z", now)) {
    throw new Error("No debe interferir con un worker que tiene lease vigente");
  }
  if (shouldDispatchWorker("completed", null, now) || shouldDispatchWorker("failed", null, now)) {
    throw new Error("No debe despachar trabajos terminados");
  }
});


Deno.test("Adaptive batching respects context budget and preserves a contiguous prefix", () => {
  const records = Array.from({ length: 50 }, (_, index) => ({
    id: `RENOU-${String(index + 1).padStart(6, "0")}`,
    descripcion: "dato ".repeat(180),
  }));
  const selected = selectAdaptiveBatch(
    "buscar patrones",
    records,
    1,
    null,
    "instrucción",
    true,
    12_000,
  );
  if (selected.cases.length < 1 || selected.cases.length >= records.length) {
    throw new Error("Debe seleccionar un prefijo parcial que entre en el presupuesto");
  }
  if (selected.contextBytes > 12_000) {
    throw new Error("El lote debe respetar el presupuesto de bytes");
  }
  if (selected.cases[0].id !== records[0].id ||
      selected.cases[selected.cases.length - 1].id !== records[selected.cases.length - 1].id) {
    throw new Error("El lote debe conservar el orden y la continuidad");
  }
  if (!selected.hasMore) throw new Error("Debe indicar que quedan expedientes");
});

Deno.test("Adaptive batching accepts one oversized case instead of silently skipping it", () => {
  const selected = selectAdaptiveBatch(
    "buscar",
    [{ id: "RENOU-1", descripcion: "x".repeat(20_000) }, { id: "RENOU-2" }],
    1,
    null,
    "instrucción",
    false,
    4_000,
  );
  if (selected.cases.length !== 1 || selected.cases[0].id !== "RENOU-1") {
    throw new Error("Un expediente grande debe procesarse solo, no omitirse");
  }
  if (!selected.hasMore) throw new Error("Debe dejar el segundo expediente pendiente");
});
