import { parseGeminiUsage } from "./usage.ts";

Deno.test("Gemini usage metadata is mapped to exact token counters", () => {
  const result = parseGeminiUsage({
    promptTokenCount: 1200,
    candidatesTokenCount: 240,
    thoughtsTokenCount: 30,
    cachedContentTokenCount: 100,
    totalTokenCount: 1470,
  });
  if (result.prompt_tokens !== 1200) throw new Error("Prompt tokens incorrectos");
  if (result.candidate_tokens !== 240) throw new Error("Candidate tokens incorrectos");
  if (result.thoughts_tokens !== 30) throw new Error("Thought tokens incorrectos");
  if (result.cached_tokens !== 100) throw new Error("Cached tokens incorrectos");
  if (result.total_tokens !== 1470) throw new Error("Total tokens incorrectos");
});

Deno.test("Missing or malformed Gemini usage values remain null, never estimated", () => {
  const result = parseGeminiUsage({
    promptTokenCount: "100",
    candidatesTokenCount: -1,
    thoughtsTokenCount: 2.5,
    totalTokenCount: undefined,
  });
  if (result.prompt_tokens !== null) throw new Error("No debe convertir texto en tokens");
  if (result.candidate_tokens !== null) throw new Error("No debe aceptar tokens negativos");
  if (result.thoughts_tokens !== null) throw new Error("No debe aceptar tokens fraccionarios");
  if (result.total_tokens !== null) throw new Error("No debe estimar tokens ausentes");
});

Deno.test("Null usage metadata returns null counters", () => {
  const result = parseGeminiUsage(null);
  if (Object.values(result).some((value) => value !== null)) {
    throw new Error("Los contadores deben quedar nulos si Gemini no entrega usageMetadata");
  }
});

Deno.test("Telemetry storage failures do not interrupt the model response path", async () => {
  const { recordGeminiUsage } = await import("./usage.ts");
  const client = {
    from: () => ({
      insert: () => Promise.reject(new Error("synthetic telemetry outage")),
    }),
  };
  await recordGeminiUsage(client, {
    request_id: "00000000-0000-4000-8000-000000000001",
    scope: "public",
    model: "gemini-2.5-flash",
    started_at: "2026-11-29T00:00:00.000Z",
    latency_ms: 1400,
    provider_latency_ms: 100,
    http_status: 200,
    outcome: "success",
    cases_scanned: 22,
    pages_read: 1,
    context_bytes: 4096,
    usage_metadata: { promptTokenCount: 10, candidatesTokenCount: 5, totalTokenCount: 15 },
  });
});
