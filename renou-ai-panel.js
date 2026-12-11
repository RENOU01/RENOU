// RENOU AI async query panel — only runs inside the authenticated admin panel.
let renouAIJobState = null;
let renouAIJobPolling = false;

function setRenouAIJobStatus(message, isError = false) {
  const el = document.getElementById("ai-job-status");
  if (!el) return;
  el.textContent = message;
  el.style.color = isError ? "#FF8478" : "#8BA3BC";
  el.style.borderColor = isError ? "rgba(255,65,54,.4)" : "rgba(57,255,20,.15)";
}

function updateInvToggleStates() {
  const admin = document.getElementById("inv-admin");
  const active = document.getElementById("inv-activo");
  const adminState = document.getElementById("inv-admin-state");
  const activeState = document.getElementById("inv-activo-state");
  if (admin && adminState) {
    adminState.textContent = admin.checked ? "SÍ · Tiene permisos de administrador" : "NO · Sin permisos de administrador";
    adminState.classList.toggle("is-on", admin.checked);
  }
  if (active && activeState) {
    activeState.textContent = active.checked ? "SÍ · Puede ingresar al panel" : "NO · Acceso al panel desactivado";
    activeState.classList.toggle("is-on", active.checked);
  }
}

function updateRenouAIJobButtons() {
  const run = document.getElementById("ai-job-run-btn");
  const resume = document.getElementById("ai-job-resume-btn");
  if (run) run.disabled = renouAIJobPolling;
  if (resume) {
    resume.disabled = !renouAIJobState || renouAIJobPolling;
    resume.style.display = renouAIJobState ? "inline-block" : "none";
  }
}

function clearRenouAIJobState() {
  renouAIJobState = null;
  renouAIJobPolling = false;
  const answer = document.getElementById("ai-job-answer");
  const progress = document.getElementById("ai-job-progress");
  if (answer) answer.textContent = "";
  if (progress) progress.textContent = "";
  setRenouAIJobStatus("Sesión cerrada. No queda ninguna credencial de trabajo en memoria.");
  updateRenouAIJobButtons();
}

async function renouPanelAIErrorMessage(error, fallback) {
  try {
    const context = error?.context;
    if (context && typeof context.clone === "function") {
      const payload = await context.clone().json();
      if (payload && typeof payload.error === "string") return payload.error;
      if (payload && typeof payload.message === "string") return payload.message;
    }
  } catch (_) {}
  return error?.message || fallback;
}

async function runRenouAIJob() {
  if (!panelSession || !panelSession.user?.id || !sb) {
    setRenouAIJobStatus("Iniciá sesión en el Panel de Investigadores para utilizar RENOU AI.", true);
    return;
  }
  if (renouAIJobPolling) return;
  if (renouAIJobState) {
    setRenouAIJobStatus('Ya existe un trabajo activo. Reanudá el seguimiento antes de iniciar otro.', true);
    updateRenouAIJobButtons();
    return;
  }

  const question = document.getElementById("ai-job-question")?.value.trim() || "";
  if (!question || question.length > 2000) {
    setRenouAIJobStatus("La consulta debe contener entre 1 y 2000 caracteres.", true);
    return;
  }

  const run = document.getElementById("ai-job-run-btn");
  const answer = document.getElementById("ai-job-answer");
  const progress = document.getElementById("ai-job-progress");
  if (run) run.disabled = true;
  if (answer) answer.textContent = "";
  if (progress) progress.textContent = "";
  setRenouAIJobStatus("Validando permisos y creando el trabajo...");

  try {
    const { data, error } = await sb.functions.invoke("renou-ai-jobs", {
      body: { action: "create", question },
      headers: { Authorization: "Bearer " + panelSession.access_token },
    });
    if (error) throw error;
    if (!data?.job_id || !data?.access_token) {
      throw new Error("La API no devolvió las credenciales del trabajo.");
    }
    if (data.scope !== "research") throw new Error("El servidor no reconoció el alcance de investigador. No se inició un análisis público.");
    renouAIJobState = { job_id: data.job_id, access_token: data.access_token };
    setRenouAIJobStatus("Consulta creada para investigador activo. Se analizarán todos los expedientes del snapshot autorizado.");
    await pollRenouAIJob();
  } catch (error) {
    setRenouAIJobStatus("No se pudo iniciar el análisis: " + (await renouPanelAIErrorMessage(error, "error desconocido")), true);
  } finally {
    if (run) run.disabled = false;
    updateRenouAIJobButtons();
  }
}

async function resumeRenouAIJob() {
  if (!renouAIJobState || !panelSession || !panelSession.user?.id || !sb || renouAIJobPolling) return;
  await pollRenouAIJob();
}

async function pollRenouAIJob() {
  if (!renouAIJobState || renouAIJobPolling) return;
  renouAIJobPolling = true;
  updateRenouAIJobButtons();
  try {
    while (renouAIJobState) {
      const currentJob = renouAIJobState;
      const { data, error } = await sb.functions.invoke("renou-ai-jobs", {
        body: {
          action: "status",
          job_id: currentJob.job_id,
          access_token: currentJob.access_token,
        },
        headers: { Authorization: "Bearer " + panelSession.access_token },
      });
      if (!renouAIJobState || renouAIJobState.job_id !== currentJob.job_id) break;
      if (error) throw error;
      if (!data) throw new Error("La API no devolvió el estado del trabajo.");

      const scanned = Number(data.progress?.cases_scanned || 0);
      const pages = Number(data.progress?.pages_processed || 0);
      const batches = Number(data.progress?.batches_processed || 0);
      const progress = document.getElementById("ai-job-progress");
      if (progress) {
        progress.textContent =
          "Expedientes procesados: " + scanned +
          " · Páginas: " + pages +
          " · Lotes: " + batches;
      }

      if (data.status === "completed") {
        const answer = document.getElementById("ai-job-answer");
        if (answer) answer.textContent = String(data.answer || "El trabajo terminó sin una respuesta textual.");
        if (data.scope !== "research") throw new Error("El trabajo no corresponde al alcance de investigador.");
        setRenouAIJobStatus("Análisis completado para el alcance de investigador activo.");
        renouAIJobState = null;
        break;
      }
      if (data.status === "failed") {
        setRenouAIJobStatus("El trabajo terminó con error: " + String(data.error_code || "error no especificado"), true);
        renouAIJobState = null;
        break;
      }

      const statusLabel = data.status === "queued"
        ? "En cola: esperando que el trabajador tome el análisis."
        : data.status === "processing"
          ? "Procesando expedientes y generando la respuesta."
          : "Estado del análisis: " + String(data.status) + ".";
      setRenouAIJobStatus(statusLabel + " Próxima comprobación en 2 segundos.");
      await new Promise((resolve) => setTimeout(resolve, 2000));
    }
  } catch (error) {
    if (!renouAIJobState) return;
    setRenouAIJobStatus(
      "Se interrumpió la consulta de estado: " + (await renouPanelAIErrorMessage(error, "error desconocido")) +
      ". El trabajo puede continuar; usá REANUDAR SEGUIMIENTO.",
      true,
    );
  } finally {
    renouAIJobPolling = false;
    updateRenouAIJobButtons();
  }
}
