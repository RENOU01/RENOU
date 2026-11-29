import { partitionCasesByBytes } from "./batches.ts";

Deno.test("Batches preserve every case exactly once and in original order", () => {
  const input = [
    { id: "RENOU-1", descripcion: "área rural" },
    { id: "RENOU-2", descripcion: "luz blanca" },
    { id: "RENOU-3", descripcion: "movimiento irregular" },
  ];
  const batches = partitionCasesByBytes(input, 60);
  const output = batches.flatMap((batch) => batch.cases);
  if (JSON.stringify(output) !== JSON.stringify(input)) {
    throw new Error("Los lotes deben preservar orden, contenido y totalidad de casos");
  }
  if (output.length !== 3 || new Set(output.map((item) => item.id)).size !== 3) {
    throw new Error("No debe omitir ni duplicar expedientes");
  }
  if (batches.some((batch) => batch.serialized_bytes > 60)) {
    throw new Error("Un lote superó el límite UTF-8");
  }
});

Deno.test("An individually oversized case fails instead of truncating it", () => {
  let failed = false;
  try {
    partitionCasesByBytes([{ id: "RENOU-LARGE", descripcion: "x".repeat(100) }], 20);
  } catch (error) {
    failed = String(error).includes("RENOU-LARGE");
  }
  if (!failed) throw new Error("Un caso grande debe producir error explícito");
});

Deno.test("Empty history returns no batches", () => {
  if (partitionCasesByBytes([], 100).length !== 0) {
    throw new Error("El historial vacío debe producir cero lotes");
  }
});
