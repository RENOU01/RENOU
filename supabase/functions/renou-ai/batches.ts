// Divide expedientes completos en lotes sin omitir ni truncar registros.
// El tamaño se calcula sobre UTF-8 JSON serializado, no sobre cantidad de casos.
const encoder = new TextEncoder();

export type CaseBatch<T extends Record<string, unknown>> = {
  cases: T[];
  serialized_bytes: number;
};

export function partitionCasesByBytes<T extends Record<string, unknown>>(
  cases: T[],
  maxBytes: number,
): CaseBatch<T>[] {
  if (!Number.isSafeInteger(maxBytes) || maxBytes < 1) {
    throw new Error("El límite de bytes debe ser un entero positivo.");
  }

  const batches: CaseBatch<T>[] = [];
  let current: T[] = [];
  let currentBytes = 2; // [] JSON delimiters

  for (const item of cases) {
    const itemBytes = encoder.encode(JSON.stringify(item)).byteLength;
    const commaBytes = current.length > 0 ? 1 : 0;
    const nextBytes = currentBytes + commaBytes + itemBytes;

    if (itemBytes + 2 > maxBytes) {
      const id = typeof item.id === "string" ? item.id : "sin-id";
      throw new Error(`El expediente ${id} excede por sí solo el límite del lote.`);
    }

    if (current.length > 0 && nextBytes > maxBytes) {
      batches.push({ cases: current, serialized_bytes: currentBytes });
      current = [];
      currentBytes = 2;
    }

    current.push(item);
    currentBytes += (current.length > 1 ? 1 : 0) + itemBytes;
  }

  if (current.length > 0) {
    batches.push({ cases: current, serialized_bytes: currentBytes });
  }

  return batches;
}
