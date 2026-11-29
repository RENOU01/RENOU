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
    const payload = body?.payload;
    const meta = body?.meta && typeof body.meta === "object" ? body.meta : {};
    const captchaToken = typeof body?.captchaToken === "string" ? body.captchaToken : "";

    if (!payload || typeof payload !== "object" || !captchaToken) {
      return jsonResponse({ error: "Faltan datos obligatorios o verificación CAPTCHA." }, 400, origin);
    }
    if (!payload.tipo || !payload.C1 || !payload.C4c || !payload.descripción) {
      return jsonResponse({ error: "El reporte no contiene los campos mínimos requeridos." }, 400, origin);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const hcaptchaSecret = Deno.env.get("HCAPTCHA_SECRET");
    const hcaptchaSitekey = Deno.env.get("HCAPTCHA_SITEKEY");

    if (!supabaseUrl || !serviceRoleKey || !hcaptchaSecret || !hcaptchaSitekey) {
      console.error("Falta configurar SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, HCAPTCHA_SECRET o HCAPTCHA_SITEKEY.");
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

    const rpcArgs = buildCreateCaseArgs(payload, meta, captchaToken);
    const rpcResponse = await fetch(
      supabaseUrl.replace(/\/$/, "") + "/rest/v1/rpc/crear_avistamiento",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "apikey": serviceRoleKey,
          "Authorization": "Bearer " + serviceRoleKey,
        },
        body: JSON.stringify(rpcArgs),
      },
    );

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
    return jsonResponse(saved, 200, origin);
  } catch (error) {
    console.error("renou-submit-case:", error);
    return jsonResponse({ error: "No se pudo procesar el reporte. Intenta nuevamente." }, 500, origin);
  }
});
