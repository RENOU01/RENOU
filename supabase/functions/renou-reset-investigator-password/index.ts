import { createClient } from "npm:@supabase/supabase-js@2";

const ALLOWED_ORIGINS = new Set([
  "https://renou01.github.io",
  "http://localhost:5500",
  "http://127.0.0.1:5500",
]);

function makeTemporaryPassword(): string {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
  const bytes = new Uint8Array(32);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (value) => alphabet[value % alphabet.length]).join("");
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  const corsOrigin = origin && ALLOWED_ORIGINS.has(origin) ? origin : "https://renou01.github.io";
  const headers = {
    "Access-Control-Allow-Origin": corsOrigin,
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "Vary": "Origin",
  };
  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") return new Response(JSON.stringify({ error: "Método no permitido." }), { status: 405, headers });

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !anonKey || !serviceKey) throw new Error("Configuración segura del servidor incompleta.");

    const authorization = req.headers.get("Authorization") ?? "";
    const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
    if (!token) return new Response(JSON.stringify({ error: "Sesión no válida. Iniciá sesión nuevamente." }), { status: 401, headers });

    const authClient = createClient(supabaseUrl, anonKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user) return new Response(JSON.stringify({ error: "No se pudo verificar la sesión." }), { status: 401, headers });

    const adminClient = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: caller, error: callerError } = await adminClient
      .from("investigadores").select("id, es_admin, activo, rol").eq("id", authData.user.id).maybeSingle();
    const callerIsAdmin = !!caller && caller.activo === true &&
      (caller.es_admin === true || caller.rol === "Administrador");
    if (callerError || !callerIsAdmin) {
      return new Response(JSON.stringify({ error: "Acceso denegado: solo administradores activos pueden resetear contraseñas." }), { status: 403, headers });
    }

    const body = await req.json();
    const investigatorId = typeof body.investigator_id === "string" ? body.investigator_id.trim() : "";
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(investigatorId)) {
      return new Response(JSON.stringify({ error: "Identificador de investigador no válido." }), { status: 400, headers });
    }

    const { data: targetProfile, error: profileError } = await adminClient
      .from("investigadores").select("id").eq("id", investigatorId).maybeSingle();
    if (profileError || !targetProfile) {
      return new Response(JSON.stringify({ error: "No se encontró la ficha del investigador." }), { status: 404, headers });
    }

    const { data: targetAuth, error: targetError } = await adminClient.auth.admin.getUserById(investigatorId);
    if (targetError || !targetAuth.user) {
      return new Response(JSON.stringify({ error: "La ficha no tiene una cuenta de acceso asociada." }), { status: 404, headers });
    }

    const temporaryPassword = makeTemporaryPassword();
    const nextAppMetadata = {
      ...(targetAuth.user.app_metadata || {}),
      renou_password_setup_required: true,
    };
    const { error: updateError } = await adminClient.auth.admin.updateUserById(investigatorId, {
      password: temporaryPassword,
      app_metadata: nextAppMetadata,
    });
    if (updateError) {
      return new Response(JSON.stringify({ error: "No se pudo restablecer la contraseña: " + updateError.message }), { status: 400, headers });
    }

    return new Response(JSON.stringify({
      ok: true,
      email: targetAuth.user.email ?? "",
      temporary_password: temporaryPassword,
      must_change_password: true,
    }), { status: 200, headers });
  } catch (error) {
    console.error("renou-reset-investigator-password:", error instanceof Error ? error.message : "internal error");
    return new Response(JSON.stringify({ error: error instanceof Error ? error.message : "Error interno al restablecer la contraseña." }), { status: 500, headers });
  }
});