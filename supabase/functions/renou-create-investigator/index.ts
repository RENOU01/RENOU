import { createClient } from "npm:@supabase/supabase-js@2";

const ALLOWED_ORIGINS = new Set([
  "https://renou01.github.io",
  "http://localhost:5500",
  "http://127.0.0.1:5500",
]);

function makeTemporaryPassword(): string {
  const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
  const bytes = new Uint8Array(28);
  crypto.getRandomValues(bytes);
  return Array.from(bytes, (value) => alphabet[value % alphabet.length]).join("");
}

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
      return new Response(JSON.stringify({ error: "Sesión no válida. Iniciá sesión nuevamente." }), { status: 401, headers });
    }

    const authClient = createClient(supabaseUrl, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user) {
      return new Response(JSON.stringify({ error: "No se pudo verificar la sesión." }), { status: 401, headers });
    }

    const adminClient = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: caller, error: callerError } = await adminClient
      .from("investigadores")
      .select("id, es_admin, activo, rol")
      .eq("id", authData.user.id)
      .maybeSingle();

    const callerIsAdmin = !!caller &&
      caller.activo === true &&
      (caller.es_admin === true || caller.rol === "Administrador");

    if (callerError || !callerIsAdmin) {
      return new Response(JSON.stringify({ error: "Acceso denegado: solo administradores activos pueden crear investigadores." }), { status: 403, headers });
    }

    const body = await req.json();
    const nombre = typeof body.nombre === "string" ? body.nombre.trim() : "";
    const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
    const rol = typeof body.rol === "string" ? body.rol.trim() : "Investigador";
    const telefono = typeof body.telefono === "string" ? body.telefono.trim() : "";
    const emailContacto = typeof body.email_contacto === "string" ? body.email_contacto.trim() : "";
    const grupo = typeof body.grupo === "string" && body.grupo.trim() ? body.grupo.trim() : "Independiente";
    const orden = Number.isInteger(body.orden) && body.orden >= 1 && body.orden <= 99 ? body.orden : 99;
    const fotoUrl = typeof body.foto_url === "string" && body.foto_url.startsWith("https://") ? body.foto_url : null;
    const esAdmin = body.es_admin === true;

    const rolesPermitidos = ["Investigador", "Investigador Senior", "Analista", "Coordinador", "Administrador"];
    if (!nombre || nombre.length > 160) {
      return new Response(JSON.stringify({ error: "Ingresá un nombre válido (máximo 160 caracteres)." }), { status: 400, headers });
    }
    if (!email || email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return new Response(JSON.stringify({ error: "Ingresá un correo electrónico válido." }), { status: 400, headers });
    }
    if (!rolesPermitidos.includes(rol)) {
      return new Response(JSON.stringify({ error: "El rol seleccionado no es válido." }), { status: 400, headers });
    }

    const temporaryPassword = makeTemporaryPassword();
    // createUser does not send an invitation or confirmation email.
    // The account is email-confirmed and must replace this temporary password at first login.
    const { data: created, error: createError } = await adminClient.auth.admin.createUser({
      email,
      password: temporaryPassword,
      email_confirm: true,
      user_metadata: { nombre, rol },
      app_metadata: { renou_password_setup_required: true },
    });

    if (createError || !created.user) {
      const message = createError?.message ?? "No se pudo crear la cuenta.";
      const status = /already|registered|exists|duplicate/i.test(message) ? 409 : 400;
      return new Response(JSON.stringify({
        error: status === 409
          ? "Ya existe una cuenta de acceso con ese correo. Revisá Authentication antes de continuar."
          : "Supabase no pudo crear la cuenta: " + message,
      }), { status, headers });
    }

    const newUser = created.user;
    const { error: profileError } = await adminClient.from("investigadores").insert({
      id: newUser.id,
      nombre,
      rol,
      telefono: telefono || null,
      email_contacto: emailContacto || null,
      es_admin: esAdmin,
      activo: true,
      grupo,
      orden,
      foto_url: fotoUrl,
    });

    if (profileError) {
      // Roll back only the account created by this request.
      await adminClient.auth.admin.deleteUser(newUser.id);
      const duplicate = profileError.code === "23505";
      return new Response(JSON.stringify({
        error: duplicate
          ? "Esta cuenta ya está vinculada a un investigador. Actualizá el directorio."
          : "No se pudo guardar la ficha RENOU. La cuenta nueva fue revertida.",
      }), { status: duplicate ? 409 : 500, headers });
    }

    return new Response(JSON.stringify({
      ok: true,
      id: newUser.id,
      email,
      invitation_sent: false,
      temporary_password: temporaryPassword,
      must_change_password: true,
    }), { status: 200, headers });
  } catch (error) {
    console.error("renou-create-investigator:", error instanceof Error ? error.message : "internal error");
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : "Error interno al crear el investigador.",
    }), { status: 500, headers });
  }
});
