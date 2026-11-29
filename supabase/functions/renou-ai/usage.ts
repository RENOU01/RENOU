export type GeminiUsageMetadata = {
  promptTokenCount?: unknown;
  candidatesTokenCount?: unknown;
  thoughtsTokenCount?: unknown;
  cachedContentTokenCount?: unknown;
  totalTokenCount?: unknown;
};

export type GeminiUsageCounts = {
  prompt_tokens: number | null;
  candidate_tokens: number | null;
  thoughts_tokens: number | null;
  cached_tokens: number | null;
  total_tokens: number | null;
};

export type UsageClient = {
  from(table: string): {
    insert(row: Record<string, unknown>): PromiseLike<{ error: unknown }>;
  };
};

export type GeminiUsageEvent = {
  request_id: string;
  scope: "public" | "research";
  model: string;
  started_at: string;
  latency_ms: number;
  provider_latency_ms: number;
  http_status: number | null;
  outcome: "success" | "provider_http_error" | "timeout" | "network_error" | "invalid_response";
  cases_scanned: number;
  pages_read: number;
  context_bytes: number;
  usage_metadata: GeminiUsageMetadata | null;
};

function safeTokenCount(value: unknown): number | null {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < 0) return null;
  return value;
}

export function parseGeminiUsage(metadata: GeminiUsageMetadata | null | undefined): GeminiUsageCounts {
  return {
    prompt_tokens: safeTokenCount(metadata?.promptTokenCount),
    candidate_tokens: safeTokenCount(metadata?.candidatesTokenCount),
    thoughts_tokens: safeTokenCount(metadata?.thoughtsTokenCount),
    cached_tokens: safeTokenCount(metadata?.cachedContentTokenCount),
    total_tokens: safeTokenCount(metadata?.totalTokenCount),
  };
}

// Registra exclusivamente métricas operativas. Nunca recibe ni almacena preguntas,
// respuestas, expedientes, coordenadas, IP, email, nombre ni ID del usuario.
export async function recordGeminiUsage(client: UsageClient, event: GeminiUsageEvent): Promise<void> {
  const counts = parseGeminiUsage(event.usage_metadata);
  try {
    const write = client.from("renou_ai_usage_events").insert({
      request_id: event.request_id,
      scope: event.scope,
      provider: "gemini",
      model: event.model,
      started_at: event.started_at,
      completed_at: new Date().toISOString(),
      outcome: event.outcome,
      http_status: event.http_status,
      latency_ms: event.latency_ms,
      provider_latency_ms: event.provider_latency_ms,
      cases_scanned: event.cases_scanned,
      pages_read: event.pages_read,
      context_bytes: event.context_bytes,
      ...counts,
    });
    // La telemetría no puede consumir el tiempo de respuesta del usuario:
    // si Supabase no confirma en 1,5 s, se abandona el intento.
    let timeoutId: ReturnType<typeof setTimeout> | undefined;
    try {
      const timeout = new Promise<"timeout">((resolve) => {
        timeoutId = setTimeout(() => resolve("timeout"), 1500);
      });
      const result = await Promise.race([write, timeout]);
      if (result === "timeout" || result.error) console.error("RENOU AI telemetry write failed.");
    } finally {
      if (timeoutId !== undefined) clearTimeout(timeoutId);
    }
  } catch {
    // Una caída de red o una excepción de Supabase nunca altera la respuesta del modelo.
    console.error("RENOU AI telemetry write failed.");
  }
}
