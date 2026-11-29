import { signedUploadToken, validUploadToken } from "./upload-auth.ts";
import { verifyHCaptcha } from "./captcha.ts";
import { buildCreateCaseArgs } from "./payload.ts";

const ALLOWED_ORIGINS = new Set(["https://renou01.github.io"]);

function jsonResponse(
  body: Record<string, unknown>,
  status: number,
  origin: string,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": origin,
      "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Vary": "Origin",
    },
  });
}

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

async function serviceRpc(
  supabaseUrl: string,
  serviceRoleKey: string,
  functionName: string,
  args: Record<string, unknown>,
): Promise<Response> {
  return await fetch(
    supabaseUrl.replace(/\/$/, "") + "/rest/v1/rpc/" + functionName,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "apikey": serviceRoleKey,
        "Authorization": "Bearer " + serviceRoleKey,
      },
      body: JSON.stringify(args),
    },
  );
}

Deno.serve(async (request: Request) => {
  const origin = request.headers.get("origin") ?? "";
  if (!ALLOWED_ORIGINS.has(origin)) {
    return new Response("Forbidden origin", { status: 403 });
  }
  if (request.method === "OPTIONS") {
    return new Response("ok", {
      headers: {
        "Access-Control-Allow-Origin": origin,
        "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Vary": "Origin",
      },
    });
  }
  if (request.method !== "POST") {
    return jsonResponse({ error: "Método no permitido." }, 405, origin);
  }

  try {
    const contentLength = Number(request.headers.get("content-length") ?? 0);
    if (contentLength > 250_000) {
      return jsonResponse({ error: "El reporte supera el tamaño permitido." }, 413, origin);
    }
    const raw = await request.text();
    if (raw.length > 250_000) {
      return jsonResponse({ error: "El reporte supera el tamaño permitido." }, 413, origin);
    }
    const body = JSON.parse(raw);
    const operation = typeof body?.operation === "string" ? body.operation : "create";
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceRoleKey) {
      console.error("Falta configurar SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY.");
      return jsonResponse({ error: "El servicio de recepción no está configurado. Intenta más tarde." }, 503, origin);
    }

    if (operation === "save-meta") {
      const caseId = typeof body?.caseId === "string" ? body.caseId : "";
      const uploadToken = typeof body?.uploadToken === "string" ? body.uploadToken : "";
      const metaData = body?.meta && typeof body.meta === "object" ? body.meta : {};
      if (!/^[A-Za-z0-9_-]{5,128}$/.test(caseId) ||
          !await validUploadToken(caseId, uploadToken, serviceRoleKey)) {
        return jsonResponse({ error: "La autorización para guardar metadatos no es válida o venció." }, 403, origin);
      }
      const metaResponse = await serviceRpc(supabaseUrl, serviceRoleKey, "guardar_meta_ip", {
        p_id: caseId,
        p_ip: request.headers.get("cf-connecting-ip"),
        p_ciudad: typeof metaData.ciudad === "string" ? metaData.ciudad : null,
        p_pais: typeof metaData.pais === "string" ? metaData.pais : null,
      });
      if (!metaResponse.ok) {
        const errorText = await metaResponse.text();
        console.error("guardar_meta_ip RPC error:", metaResponse.status, errorText.slice(0, 1000));
        return jsonResponse({ error: "No se pudieron guardar los metadatos autorizados." }, 400, origin);
      }
      return jsonResponse({ ok: true }, 200, origin);
    }

    if (operation === "attach-media") {
      const caseId = typeof body?.caseId === "string" ? body.caseId : "";
      const uploadToken = typeof body?.uploadToken === "string" ? body.uploadToken : "";
      const urls = Array.isArray(body?.urls) ? body.urls : [];
      if (!/^[A-Za-z0-9_-]{5,128}$/.test(caseId) || urls.length < 1 || urls.length > 40 ||
          urls.some((url: unknown) => typeof url !== "string" || url.length > 2048)) {
        return jsonResponse({ error: "Datos de adjuntos inválidos." }, 400, origin);
      }
      if (!await validUploadToken(caseId, uploadToken, serviceRoleKey)) {
        return jsonResponse({ error: "La autorización para adjuntar archivos no es válida o venció." }, 403, origin);
      }
      const attachResponse = await serviceRpc(supabaseUrl, serviceRoleKey, "adjuntar_media", {
        p_id: caseId,
        p_urls: urls,
      });
      if (!attachResponse.ok) {
        const errorText = await attachResponse.text();
        console.error("adjuntar_media RPC error:", attachResponse.status, errorText.slice(0, 1000));
        return jsonResponse({ error: "No se pudieron asociar los archivos al reporte." }, 400, origin);
      }
      return jsonResponse({ ok: true }, 200, origin);
    }

    if (operation !== "create") {
      return jsonResponse({ error: "Operación no permitida." }, 400, origin);
    }

    const payload = body?.payload;
    const meta = body?.meta && typeof body.meta === "object" ? body.meta : {};
    const captchaToken = typeof body?.captchaToken === "string" ? body.captchaToken : "";

    if (!payload || typeof payload !== "object" || !captchaToken) {
      return jsonResponse({ error: "Faltan datos obligatorios o verificación CAPTCHA." }, 400, origin);
    }
    if (!payload.tipo || !payload.C1 || !payload.C4c || !payload.descripción) {
      return jsonResponse({ error: "El reporte no contiene los campos mínimos requeridos." }, 400, origin);
    }

    const hcaptchaSecret = Deno.env.get("HCAPTCHA_SECRET");
    // El sitekey es público y ya está publicado en el formulario; solo el secreto
    // privado debe configurarse en los secretos de la Edge Function.
    const hcaptchaSitekey = Deno.env.get("HCAPTCHA_SITEKEY") || "8e449adc-3700-45fa-b602-596e746c2744";

    if (!supabaseUrl || !serviceRoleKey || !hcaptchaSecret) {
      console.error("Falta configurar SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY o HCAPTCHA_SECRET.");
      return jsonResponse({ error: "El servicio de recepción no está configurado. Intenta más tarde." }, 503, origin);
    }

    const captchaValid = await verifyHCaptcha(
      captchaToken,
      hcaptchaSecret,
      hcaptchaSitekey,
    );
    if (!captchaValid) {
      return jsonResponse({ error: "La verificación de seguridad falló. Completa nuevamente el CAPTCHA." }, 403, origin);
    }

    // Rate limit por IP real del cliente, recibida del proxy de Supabase.
    // No usar inet_client_addr() dentro de PostgreSQL: identifica al pool de conexiones,
    // no al navegador, y podría bloquear a todos los usuarios detrás de Edge.
    const clientIp = request.headers.get("cf-connecting-ip") ?? "shared-public-bucket";
    const rateKey = await sha256("report:" + clientIp);
    const rateResponse = await serviceRpc(supabaseUrl, serviceRoleKey, "renou_ai_consume_rate_limit", {
      p_key_hash: rateKey,
      p_limit: 10,
    });
    if (!rateResponse.ok) {
      console.error("Report rate limit RPC error:", rateResponse.status, (await rateResponse.text()).slice(0, 1000));
      return jsonResponse({ error: "No se pudo verificar el límite de reportes. Intenta nuevamente." }, 503, origin);
    }
    const rateResult = await rateResponse.json();
    if (!rateResult?.allowed) {
      return jsonResponse({ error: "Se alcanzó el límite de 10 reportes por hora desde esta conexión." }, 429, origin);
    }

    const rpcArgs = buildCreateCaseArgs(payload, meta, captchaToken);
    const rpcResponse = await serviceRpc(supabaseUrl, serviceRoleKey, "crear_avistamiento", rpcArgs);

    if (!rpcResponse.ok) {
      const errorText = await rpcResponse.text();
      console.error("crear_avistamiento RPC error:", rpcResponse.status, errorText.slice(0, 1000));
      return jsonResponse({ error: "No se pudo guardar el reporte. Revisa los datos e intenta nuevamente." }, 400, origin);
    }

    const data = await rpcResponse.json();
    const saved = Array.isArray(data) ? data[0] : data;
    if (!saved || typeof saved.id !== "string" || !saved.id) {
      console.error("crear_avistamiento respondió sin ID.");
      return jsonResponse({ error: "La base de datos no confirmó el registro del reporte." }, 502, origin);
    }
    let metaSaved = true;
    if (meta && typeof meta === "object" &&
        (meta.ip || meta.ciudad || meta.pais)) {
      const metaResponse = await serviceRpc(supabaseUrl, serviceRoleKey, "guardar_meta_ip", {
        p_id: saved.id,
        p_ip: typeof meta.ip === "string" ? meta.ip : null,
        p_ciudad: typeof meta.ciudad === "string" ? meta.ciudad : null,
        p_pais: typeof meta.pais === "string" ? meta.pais : null,
      });
      if (!metaResponse.ok) {
        metaSaved = false;
        console.error("guardar_meta_ip RPC error:", metaResponse.status, (await metaResponse.text()).slice(0, 1000));
      }
    }

    const uploadToken = await signedUploadToken(saved.id, Date.now(), serviceRoleKey);
    return jsonResponse({ ...saved, uploadToken, metaSaved }, 200, origin);
  } catch (error) {
    console.error("renou-submit-case:", error);
    return jsonResponse({ error: "No se pudo procesar el reporte. Intenta nuevamente." }, 500, origin);
  }
});
