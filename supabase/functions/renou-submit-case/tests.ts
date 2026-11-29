import { verifyHCaptcha } from "./captcha.ts";
import { buildCreateCaseArgs } from "./payload.ts";

Deno.test("hCaptcha sends URL-encoded data and requires success=true", async () => {
  let requestBody = "";
  const fakeFetch: typeof fetch = async (_input, init) => {
    requestBody = String(init?.body ?? "");
    if (init?.method !== "POST") throw new Error("Método incorrecto");
    if (new Headers(init.headers).get("Content-Type") !== "application/x-www-form-urlencoded") {
      throw new Error("Content-Type incorrecto");
    }
    return new Response(JSON.stringify({ success: true }), { status: 200 });
  };
  const ok = await verifyHCaptcha("token-valid-123456", "secret-value", "site-key", fakeFetch);
  if (!ok) throw new Error("Debió aceptar success=true");
  const form = new URLSearchParams(requestBody);
  if (form.get("secret") !== "secret-value" || form.get("response") !== "token-valid-123456" || form.get("sitekey") !== "site-key") {
    throw new Error("Los parámetros enviados no son correctos");
  }
});

Deno.test("hCaptcha rejects invalid, missing, expired, and failed tokens", async () => {
  const failedFetch: typeof fetch = async () =>
    new Response(JSON.stringify({ success: false }), { status: 200 });
  if (await verifyHCaptcha("token-invalid-123456", "secret", "site", failedFetch)) {
    throw new Error("No debe aceptar success=false");
  }
  if (await verifyHCaptcha("", "secret", "site", failedFetch)) throw new Error("No debe aceptar token vacío");
  if (await verifyHCaptcha("token-valid-123456", "", "site", failedFetch)) throw new Error("No debe aceptar secreto vacío");
});

Deno.test("hCaptcha fails closed on HTTP and network errors", async () => {
  const httpError: typeof fetch = async () => new Response("error", { status: 503 });
  const networkError: typeof fetch = async () => { throw new Error("network failure"); };
  if (await verifyHCaptcha("token-valid-123456", "secret", "site", httpError)) throw new Error("No debe aceptar HTTP 503");
  if (await verifyHCaptcha("token-valid-123456", "secret", "site", networkError)) throw new Error("No debe aceptar error de red");
});

Deno.test("create RPC payload preserves GPS decimal strings beyond JavaScript number precision", () => {
  const lat = "-34.123456789123456789";
  const lon = "-56.987654321987654321";
  const args = buildCreateCaseArgs({ lat, lon, C5la: lat, C5lo: lon }, {}, "captcha-token");
  if (args.p_lat !== lat || args.p_lon !== lon || args.p_c5la !== lat || args.p_c5lo !== lon) {
    throw new Error("El payload convirtió o alteró la cadena decimal GPS original");
  }
});

Deno.test("create RPC payload preserves original GPS coordinates and public incident fields", () => {
  const p = {
    tipo: "LP", A1: "anónimo", A2: "si", C1: "2026-11-29", C2: "21:00",
    C3: "aprox", C4p: "Uruguay", C4d: "Montevideo", C4c: "Montevideo",
    C4dir: "Av. 18 de Julio 1234", C5la: -34.90581234, C5lo: -56.19134789,
    lat: -34.90581234, lon: -56.19134789, D1: ["LP"], D2: ["Verde"],
    D3: "1", D4: ["Lineal"], D5: "No", D5d: null, E1: "Despejado",
    E2: "Buena", E3: "1-5m", F1: "2", F3: "No",
    descripción: "Luz sobre la avenida", extra: "Sin datos adicionales",
    I1: true, I2: false, I3: false, I4: false, J1: "anónimo", anónimo: true,
  };
  const args = buildCreateCaseArgs(p, { navegador: "Firefox" }, "captcha-token");
  if (args.p_lat !== -34.90581234 || args.p_lon !== -56.19134789) throw new Error("Se alteró la precisión GPS");
  if (args.p_c5la !== -34.90581234 || args.p_c5lo !== -56.19134789) throw new Error("Se alteró el GPS reportado");
  if (args.p_c4dir !== "Av. 18 de Julio 1234" || args.p_descripcion !== "Luz sobre la avenida") {
    throw new Error("Se perdió la ubicación o descripción pública del fenómeno");
  }
  if (args.p_meta_navegador !== "Firefox" || args.p_captcha_token !== "captcha-token") {
    throw new Error("Se perdieron metadatos autorizados o token CAPTCHA");
  }
});
