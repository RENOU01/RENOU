import { createClient } from "npm:@supabase/supabase-js@2";

const ALLOWED_ORIGINS = new Set([
  "https://renou01.github.io",
  "http://localhost:5500",
  "http://127.0.0.1:5500",
]);

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("origin");
  const corsOrigin = origin && ALLOWED_ORIGINS.has(origin)
    ? origin
    : "https://renou01.github.io";
  const headers = {
    "Access-Control-Allow-Origin": corsOrigin,
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "Vary": "Origin",
  };

  if (req.method === "OPTIONS") return new Response("ok", { headers });
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Método no permitido." }), { status: 405, headers });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !anonKey || !serviceKey) {
      throw new Error("Configuración segura del servidor incompleta.");
    }

    const authorization = req.headers.get("Authorization") ?? "";
    const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
    if (!token) {
      return new Response(JSON.stringify({ error: "Sesión no válida." }), { status: 401, headers });
    }

    const authClient = createClient(supabaseUrl, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user || !authData.user.email) {
      return new Response(JSON.stringify({ error: "No se pudo validar la sesión." }), { status: 401, headers });
    }

    const body = await req.json();
    const temporaryPassword = typeof body.temporary_password === "string" ? body.temporary_password : "";
    const newPassword = typeof body.new_password === "string" ? body.new_password : "";
    if (!temporaryPassword || temporaryPassword.length > 128) {
      return new Response(JSON.stringify({ error: "La contraseña temporal no es válida." }), { status: 400, headers });
    }
    if (newPassword.length < 12 || newPassword.length > 128) {
      return new Response(JSON.stringify({ error: "La nueva contraseña debe tener entre 12 y 128 caracteres." }), { status: 400, headers });
    }
    if (temporaryPassword === newPassword) {
      return new Response(JSON.stringify({ error: "La nueva contraseña debe ser diferente de la temporal." }), { status: 400, headers });
    }

    const adminClient = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: targetData, error: targetError } = await adminClient.auth.admin.getUserById(authData.user.id);
    if (targetError || !targetData.user) {
      return new Response(JSON.stringify({ error: "No se pudo recuperar la cuenta." }), { status: 404, headers });
    }

    if (targetData.user.app_metadata?.renou_password_setup_required !== true) {
      return new Response(JSON.stringify({ error: "Esta cuenta no requiere configuración inicial de contraseña." }), { status: 409, headers });
    }

    // Verify that the caller knows the temporary password issued by RENOU.
    const { data: verified, error: verifyError } = await authClient.auth.signInWithPassword({
      email: authData.user.email,
      password: temporaryPassword,
    });
    if (verifyError || verified.user?.id !== authData.user.id) {
      return new Response(JSON.stringify({ error: "La contraseña temporal no coincide." }), { status: 401, headers });
    }

    const nextAppMetadata = {
      ...(targetData.user.app_metadata || {}),
      renou_password_setup_required: false,
    };
    const { error: updateError } = await adminClient.auth.admin.updateUserById(authData.user.id, {
      password: newPassword,
      app_metadata: nextAppMetadata,
    });
    if (updateError) {
      return new Response(JSON.stringify({ error: "No se pudo guardar la nueva contraseña: " + updateError.message }), { status: 400, headers });
    }

    return new Response(JSON.stringify({ ok: true }), { status: 200, headers });
  } catch (error) {
    console.error("renou-complete-first-login:", error instanceof Error ? error.message : "internal error");
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : "Error interno al establecer la contraseña.",
    }), { status: 500, headers });
  }
});
