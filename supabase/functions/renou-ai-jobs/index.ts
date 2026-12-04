import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { containsLikelyPersonalData, extractBearerToken, resolveAccessScope } from "../renou-ai/privacy.ts";
import { shouldDispatchWorker } from "../renou-ai/job_protocol.ts";

const URL = Deno.env.get("SUPABASE_URL")!;
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY")!;
const WORKER_SECRET = Deno.env.get("RENOU_AI_WORKER_SECRET")!;
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const encoder = new TextEncoder();
// Supabase Edge Runtime provides this global; declare it for Deno type checking.
declare const EdgeRuntime: { waitUntil(promise: Promise<unknown>): void };
const origins = new Set([
  "https://renou01.github.io",
  "http://localhost:5500",
  "http://127.0.0.1:5500",
]);

function response(status: number, body: Record<string, unknown>, origin: string | null) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Access-Control-Allow-Origin": origin && origins.has(origin) ? origin : "https://renou01.github.io",
      "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info, x-supabase-api-version, x-supabase-client-platform, x-supabase-client-platform-version, x-supabase-client-runtime, x-supabase-client-runtime-version",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Content-Type": "application/json; charset=utf-8",
      "Vary": "Origin",
    },
  });
}

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(value));
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}

function randomToken(): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(32)), (b) =>
    b.toString(16).padStart(2, "0")
  ).join("");
}

async function kickWorker(jobId: string): Promise<void> {
  if (!URL || !ANON_KEY || !WORKER_SECRET) return;
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const workerResponse = await fetch(`${URL}/functions/v1/renou-ai-worker`, {
        method: "POST",
        headers: {
          "apikey": ANON_KEY,
          "x-renou-worker-secret": WORKER_SECRET,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ job_id: jobId }),
        signal: AbortSignal.timeout(40000),
      });
      const result = await workerResponse.json().catch(() => ({}));
      if (!workerResponse.ok) {
        console.error("RENOU AI immediate worker dispatch failed:", workerResponse.status);
        return;
      }
      if (result?.more_batches !== true) return;
    } catch (error) {
      console.error("RENOU AI immediate worker dispatch failed:", error);
      return;
    }
  }
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  if (req.method === "OPTIONS") return new Response("ok", { headers: {
    "Access-Control-Allow-Origin": origin && origins.has(origin) ? origin : "https://renou01.github.io",
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info, x-supabase-api-version, x-supabase-client-platform, x-supabase-client-platform-version, x-supabase-client-runtime, x-supabase-client-runtime-version",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
  }});
  if (req.method !== "POST") return response(405, { error: "Método no permitido." }, origin);
  if (origin && !origins.has(origin)) return response(403, { error: "Origen no autorizado." }, origin);

  try {
    if (!URL || !SERVICE_KEY || !ANON_KEY) {
      return response(503, { error: "El servicio de trabajos no está configurado." }, origin);
    }
    const raw = await req.text();
    if (encoder.encode(raw).byteLength > 8192) return response(413, { error: "Solicitud demasiado grande." }, origin);
    let body: Record<string, unknown>;
    try {
      const parsed = JSON.parse(raw);
      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) throw new Error("invalid");
      body = parsed as Record<string, unknown>;
    } catch {
      return response(400, { error: "JSON inválido." }, origin);
    }

    const admin = createClient(URL, SERVICE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });
    const action = body.action;

    if (action === "status") {
      const jobId = typeof body.job_id === "string" ? body.job_id : "";
      const token = typeof body.access_token === "string" ? body.access_token : "";
      if (!/^[0-9a-f-]{36}$/i.test(jobId) || !/^[0-9a-f]{64}$/.test(token)) {
        return response(400, { error: "Identificador o credencial de trabajo inválidos." }, origin);
      }
      const { data: job, error } = await admin.from("renou_ai_jobs")
        .select("id,scope,owner_user_id,status,lease_until,cases_scanned,pages_processed,batches_processed,geo_cases_with_coordinates,geo_cases_without_coordinates,geo_invalid_coordinates,geo_pairs_1km,geo_pairs_5km,geo_pairs_10km,geo_pairs_25km,geo_nearest_pair,final_answer,last_error_code,created_at,updated_at,expires_at")
        .eq("id", jobId)
        .eq("access_token_hash", await sha256(token))
        .maybeSingle();
      if (error) return response(503, { error: "No se pudo consultar el trabajo." }, origin);
      if (!job || new Date(job.expires_at).getTime() <= Date.now()) {
        return response(404, { error: "Trabajo no encontrado o vencido." }, origin);
      }
      if (job.scope === "research") {
        const auth = req.headers.get("authorization") || "";
        const bearerToken = extractBearerToken(auth);
        if (!bearerToken) return response(401, { error: "Se requiere sesión investigadora." }, origin);
        const authClient = createClient(URL, ANON_KEY, {
          auth: { persistSession: false, autoRefreshToken: false },
          global: { headers: { Authorization: auth } },
        });
        const { data: userData, error: userError } = await authClient.auth.getUser(bearerToken);
        if (userError || !userData.user || userData.user.id !== job.owner_user_id) {
          return response(403, { error: "No autorizado para consultar este trabajo." }, origin);
        }
      }
      if (shouldDispatchWorker(job.status, job.lease_until)) EdgeRuntime.waitUntil(kickWorker(job.id));
      return response(200, {
        job_id: job.id,
        status: job.status,
        scope: job.scope,
        progress: {
          cases_scanned: job.cases_scanned,
          pages_processed: job.pages_processed,
          batches_processed: job.batches_processed,
        },
        geospatial: {
          cases_with_coordinates: job.geo_cases_with_coordinates,
          cases_without_coordinates: job.geo_cases_without_coordinates,
          invalid_coordinates: job.geo_invalid_coordinates,
          pairs_within_1km: job.geo_pairs_1km,
          pairs_within_5km: job.geo_pairs_5km,
          pairs_within_10km: job.geo_pairs_10km,
          pairs_within_25km: job.geo_pairs_25km,
          nearest_pair: job.geo_nearest_pair,
        },
        answer: job.status === "completed" ? job.final_answer : null,
        error_code: job.status === "failed" ? job.last_error_code : null,
        created_at: job.created_at,
        updated_at: job.updated_at,
        expires_at: job.expires_at,
      }, origin);
    }

    if (action !== "create") return response(400, { error: "Acción no reconocida." }, origin);
    const question = typeof body.question === "string" ? body.question.trim() : "";
    if (!question || question.length > 2000) {
      return response(400, { error: "La consulta debe tener entre 1 y 2000 caracteres." }, origin);
    }
    if (containsLikelyPersonalData(question.normalize("NFKC"))) {
      return response(400, { error: "La consulta parece contener datos personales. Consultá por hechos y ubicaciones del fenómeno." }, origin);
    }

    let userId: string | null = null;
    const authHeader = req.headers.get("authorization") || "";
    const apiKeyHeader = req.headers.get("apikey") || "";
    if (authHeader) {
      const bearerToken = extractBearerToken(authHeader);
      if (!bearerToken) return response(401, { error: "Token de acceso inválido." }, origin);
      // Supabase JS puede enviar la clave pública como Authorization por defecto.
      // Si coincide con apikey, es una llamada anónima, no una sesión de usuario.
      if (bearerToken !== apiKeyHeader) {
        const authClient = createClient(URL, ANON_KEY, {
          auth: { persistSession: false, autoRefreshToken: false },
          global: { headers: { Authorization: authHeader } },
        });
        const { data, error } = await authClient.auth.getUser(bearerToken);
        if (error || !data.user) return response(401, { error: "La sesión no es válida." }, origin);
        userId = data.user.id;
      }
    }

    let scope: "public" | "research" = "public";
    if (userId) {
      const { data: investigator, error } = await admin.from("investigadores")
        .select("id").eq("id", userId).eq("activo", true).maybeSingle();
      if (error) return response(503, { error: "No se pudo verificar la cuenta investigadora." }, origin);
      scope = resolveAccessScope(!!investigator);
    }

    const { data: config, error: configError } = await admin.from("renou_ai_config")
      .select("enabled_public,enabled_research,provider,model,public_requests_per_hour,research_requests_per_hour,max_output_tokens,temperature,system_prompt")
      .eq("id", 1).single();
    if (configError || !config) return response(503, { error: "No se pudo leer la configuración RENOU AI." }, origin);
    if (scope === "public" && config.enabled_public !== true) return response(403, { error: "La IA pública está desactivada." }, origin);
    if (scope === "research" && config.enabled_research !== true) return response(403, { error: "La IA para investigadores está desactivada." }, origin);
    if (!GEMINI_KEY) return response(503, { error: "El proveedor de IA no está configurado." }, origin);
    if (!WORKER_SECRET) return response(503, { error: "El trabajador asíncrono no está configurado." }, origin);
    if (config.provider !== "gemini" || !/^[a-zA-Z0-9._-]{1,100}$/.test(config.model || "")) {
      return response(503, { error: "Proveedor o modelo de IA no válido." }, origin);
    }
    const maxOutputTokens = Number(config.max_output_tokens);
    const temperature = Number(config.temperature);
    const systemPrompt = String(config.system_prompt || "");
    if (!Number.isInteger(maxOutputTokens) || maxOutputTokens < 64 || maxOutputTokens > 8192 ||
      !Number.isFinite(temperature) || temperature < 0 || temperature > 1 || systemPrompt.length > 12000) {
      return response(503, { error: "La configuración de generación no es válida." }, origin);
    }

    // La señal de vida es observabilidad, no una barrera: el trabajo se despacha directamente al crearlo.

    const edgeIp = req.headers.get("cf-connecting-ip") || "shared-public-bucket";
    const identity = scope === "research" ? `research:${userId}` : `public:${edgeIp}`;
    const { data: limit, error: limitError } = await admin.rpc("renou_ai_consume_rate_limit", {
      p_key_hash: await sha256(identity),
      p_limit: scope === "research" ? Number(config.research_requests_per_hour) : Number(config.public_requests_per_hour),
    });
    if (limitError) return response(503, { error: "No se pudo verificar el límite horario." }, origin);
    if (!limit?.allowed) return response(429, { error: "Se alcanzó el límite horario de consultas." }, origin);

    const snapshotCreatedAt = new Date().toISOString();
    const { data: lastCase, error: caseError } = await admin.from("avistamientos")
      .select("id").order("id", { ascending: false }).limit(1).maybeSingle();
    if (caseError) return response(503, { error: "No se pudo fijar el historial RENOU." }, origin);
    if (!lastCase?.id) return response(422, { error: "No hay expedientes para analizar." }, origin);

    const accessToken = randomToken();
    const { data: job, error: insertError } = await admin.from("renou_ai_jobs").insert({
      scope,
      owner_user_id: scope === "research" ? userId : null,
      access_token_hash: await sha256(accessToken),
      question,
      provider: config.provider,
      model: config.model,
      max_output_tokens: maxOutputTokens,
      temperature,
      system_prompt: systemPrompt,
      snapshot_until_id: lastCase.id,
      snapshot_created_at: snapshotCreatedAt,
    }).select("id,status,expires_at").single();
    if (insertError || !job) {
      console.error("RENOU AI job creation failed.");
      return response(503, { error: "No se pudo crear el trabajo de análisis." }, origin);
    }

    EdgeRuntime.waitUntil(kickWorker(job.id));

    return response(202, {
      job_id: job.id,
      access_token: accessToken,
      status: job.status,
      scope,
      snapshot_until_id: lastCase.id,
      expires_at: job.expires_at,
      message: "Consulta recibida. El análisis se procesará en segundo plano.",
    }, origin);
  } catch (error) {
    console.error("RENOU AI jobs error:", error);
    return response(500, { error: "Error interno del servicio de trabajos." }, origin);
  }
});
