// RENOU AI — interfaz pública e investigadora.
let renouChatInitialized = false;
let renouChatResearcher = false;
let renouChatPolling = false;
let renouChatJob = null;
let renouChatSession = null;

function renouChatEl(id) { return document.getElementById(id); }

function renouChatStatus(message, isError = false) {
  const el = renouChatEl("renou-ai-status");
  if (!el) return;
  el.textContent = message;
  el.style.color = isError ? "#FF8478" : "#8BA3BC";
  el.style.borderColor = isError ? "rgba(255,65,54,.4)" : "rgba(57,255,20,.18)";
}

function renouChatAuthView() {
  const login = renouChatEl("renou-ai-login-fields");
  const signed = renouChatEl("renou-ai-signed-in");
  const role = renouChatEl("renou-ai-role");
  if (login) login.style.display = renouChatResearcher ? "none" : "block";
  if (signed) signed.style.display = renouChatResearcher ? "flex" : "none";
  if (role) role.textContent = renouChatResearcher
    ? "Sesión investigadora activa · acceso a todos los expedientes"
    : "Consulta pública · solo expedientes publicados";
}

async function renouChatCheckSession() {
  if (!sb || !isCfg) return;
  const { data, error } = await sb.auth.getSession();
  if (error) throw error;
  renouChatSession = data?.session || panelSession || null;
  renouChatResearcher = false;
  if (renouChatSession?.user?.id) {
    const { data: profile, error: profileError } = await sb
      .from("investigadores")
      .select("id,nombre,rol,activo")
      .eq("id", renouChatSession.user.id)
      .eq("activo", true)
      .maybeSingle();
    if (profileError) throw new Error("No se pudo verificar el permiso de investigador.");
    if (profile) {
      renouChatResearcher = true;
      const label = renouChatEl("renou-ai-investigator-name");
      if (label) label.textContent = (profile.nombre || "Investigador") + (profile.rol ? " · " + profile.rol : "");
    } else {
      await sb.auth.signOut();
      renouChatSession = null;
    }
  }
  renouChatAuthView();
}

async function initRenouAIChat() {
  if (!renouChatInitialized) {
    renouChatInitialized = true;
    const form = renouChatEl("renou-ai-question");
    if (form) form.addEventListener("keydown", (event) => {
      if ((event.ctrlKey || event.metaKey) && event.key === "Enter") submitRenouAIChat();
    });
  }
  if (!sb || !isCfg) {
    renouChatStatus("RENOU no está conectado a Supabase. No se pueden iniciar consultas.", true);
    return;
  }
  try {
    await renouChatCheckSession();
    renouChatStatus(renouChatResearcher
      ? "Sesión verificada. Tus consultas incluirán expedientes publicados y no publicados."
      : "Asistente disponible. Las consultas públicas utilizan exclusivamente expedientes publicados.");
  } catch (error) {
    renouChatStatus(error?.message || "No se pudo verificar la sesión.", true);
  }
}

async function loginRenouAIResearcher() {
  if (!sb || !isCfg) return renouChatStatus("No hay conexión con RENOU.", true);
  const email = renouChatEl("renou-ai-email")?.value.trim() || "";
  const password = renouChatEl("renou-ai-password")?.value || "";
  if (!email || !password) return renouChatStatus("Ingresá correo y contraseña.", true);
  const button = renouChatEl("renou-ai-login-btn");
  if (button) { button.disabled = true; button.textContent = "VERIFICANDO…"; }
  try {
    const { data, error } = await sb.auth.signInWithPassword({ email, password });
    if (error) throw error;
    const { data: profile, error: profileError } = await sb
      .from("investigadores")
      .select("id,nombre,rol,activo")
      .eq("id", data.user.id)
      .eq("activo", true)
      .maybeSingle();
    if (profileError) throw new Error("No se pudo verificar el permiso de investigador.");
    if (!profile) {
      await sb.auth.signOut();
      throw new Error("La cuenta no corresponde a un investigador activo de RENOU.");
    }
    renouChatSession = data.session;
    renouChatResearcher = true;
    const label = renouChatEl("renou-ai-investigator-name");
    if (label) label.textContent = (profile.nombre || "Investigador") + (profile.rol ? " · " + profile.rol : "");
    if (renouChatEl("renou-ai-password")) renouChatEl("renou-ai-password").value = "";
    renouChatAuthView();
    renouChatStatus("Acceso investigador verificado. Las consultas abarcarán todos los expedientes, publicados y no publicados.");
  } catch (error) {
    renouChatStatus(error?.message || "No se pudo iniciar sesión.", true);
  } finally {
    if (button) { button.disabled = false; button.textContent = "INGRESAR COMO INVESTIGADOR"; }
  }
}

async function logoutRenouAIResearcher() {
  if (renouChatPolling) return renouChatStatus("Esperá a que termine la consulta antes de cerrar la sesión.", true);
  try {
    if (panelSession && typeof doLogout === "function") {
      await doLogout();
    } else if (sb) {
      await sb.auth.signOut();
    }
    renouChatSession = null;
    renouChatResearcher = false;
    renouChatAuthView();
    renouChatStatus("Sesión cerrada. Podés continuar usando la consulta pública.");
  } catch (error) {
    renouChatStatus(error?.message || "No se pudo cerrar la sesión.", true);
  }
}

async function submitRenouAIChat() {
  if (!sb || !isCfg) return renouChatStatus("RENOU no está conectado a Supabase.", true);
  if (renouChatPolling || renouChatJob) return renouChatStatus("Ya hay una consulta en curso.", true);
  const questionEl = renouChatEl("renou-ai-question");
  const question = questionEl?.value.trim() || "";
  if (!question || question.length > 2000) return renouChatStatus("Escribí una consulta de entre 1 y 2000 caracteres.", true);
  const button = renouChatEl("renou-ai-submit");
  const answer = renouChatEl("renou-ai-answer");
  const progress = renouChatEl("renou-ai-progress");
  if (button) { button.disabled = true; button.textContent = "CREANDO CONSULTA…"; }
  if (answer) answer.textContent = "";
  if (progress) progress.textContent = "";
  renouChatStatus("Validando permisos y enviando la consulta…");
  try {
    const { data, error } = await sb.functions.invoke("renou-ai-jobs", {
      body: { action: "create", question },
      headers: renouChatSession?.access_token
        ? { Authorization: "Bearer " + renouChatSession.access_token }
        : {},
    });
    if (error) throw error;
    if (!data?.job_id || !data?.access_token) throw new Error(data?.error || "El servidor no devolvió las credenciales de la consulta.");
    renouChatJob = { job_id: data.job_id, access_token: data.access_token };
    const scopeText = data.scope === "research" ? "investigador: todos los expedientes" : "público: expedientes publicados";
    renouChatStatus("Consulta aceptada · alcance " + scopeText + ". El procesamiento se realiza en segundo plano.");
    if (questionEl) questionEl.value = "";
    await pollRenouAIChat();
  } catch (error) {
    renouChatStatus(error?.message || "No se pudo iniciar la consulta.", true);
  } finally {
    if (button) { button.disabled = false; button.textContent = "CONSULTAR RENOU AI"; }
  }
}

async function pollRenouAIChat() {
  if (!renouChatJob || renouChatPolling) return;
  renouChatPolling = true;
  const button = renouChatEl("renou-ai-submit");
  if (button) { button.disabled = true; button.textContent = "ANALIZANDO…"; }
  try {
    while (renouChatJob) {
      const current = renouChatJob;
      const { data, error } = await sb.functions.invoke("renou-ai-jobs", {
        body: { action: "status", job_id: current.job_id, access_token: current.access_token },
        headers: renouChatSession?.access_token
          ? { Authorization: "Bearer " + renouChatSession.access_token }
          : {},
      });
      if (!renouChatJob || renouChatJob.job_id !== current.job_id) break;
      if (error) throw error;
      if (!data) throw new Error("El servidor no devolvió el estado de la consulta.");
      const progress = data.progress || {};
      const geo = data.geospatial || {};
      const progressEl = renouChatEl("renou-ai-progress");
      if (progressEl) {
        progressEl.textContent = "Expedientes revisados: " + Number(progress.cases_scanned || 0) +
          " · Páginas: " + Number(progress.pages_processed || 0) +
          " · Lotes: " + Number(progress.batches_processed || 0) +
          " · Con GPS: " + Number(geo.cases_with_coordinates || 0);
      }
      if (data.status === "completed") {
        const answer = renouChatEl("renou-ai-answer");
        if (answer) answer.textContent = String(data.answer || "El análisis terminó sin respuesta textual.");
        renouChatStatus("Consulta completada. Se procesó todo el snapshot del alcance indicado.");
        renouChatJob = null;
        break;
      }
      if (data.status === "failed") {
        renouChatStatus("La consulta terminó con error: " + String(data.error_code || "error no especificado"), true);
        renouChatJob = null;
        break;
      }
      renouChatStatus("Procesando en segundo plano (" + String(data.status) + "). El worker se ejecuta automáticamente; mantené esta página abierta.");
      await new Promise(resolve => setTimeout(resolve, 15000));
    }
  } catch (error) {
    renouChatStatus((error?.message || "Error consultando el estado.") + " La tarea puede seguir en segundo plano; no inicies otra consulta hasta verificar su estado.", true);
  } finally {
    renouChatPolling = false;
    if (button) { button.disabled = false; button.textContent = "CONSULTAR RENOU AI"; }
  }
}
