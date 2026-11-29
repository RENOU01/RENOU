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

async function runRenouAIJob() {
  if (!panelIsAdmin || !panelSession || !sb) {
    setRenouAIJobStatus("Iniciá sesión como administrador para utilizar esta herramienta.", true);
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
    });
    if (error) throw error;
    if (!data?.job_id || !data?.access_token) {
      throw new Error("La API no devolvió las credenciales del trabajo.");
    }
    renouAIJobState = { job_id: data.job_id, access_token: data.access_token };
    setRenouAIJobStatus("Trabajo creado. Alcance: " + (data.scope === "research" ? "investigador activo (todos los casos)" : "público (casos publicados)") + ". El análisis continuará en segundo plano aunque cierres esta sección.");
    await pollRenouAIJob();
  } catch (error) {
    setRenouAIJobStatus("No se pudo iniciar el análisis: " + (error?.message || "error desconocido"), true);
  } finally {
    if (run) run.disabled = false;
    updateRenouAIJobButtons();
  }
}

async function resumeRenouAIJob() {
  if (!renouAIJobState || !panelSession || !sb || renouAIJobPolling) return;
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
      });
      if (!renouAIJobState || renouAIJobState.job_id !== currentJob.job_id) break;
      if (error) throw error;
      if (!data) throw new Error("La API no devolvió el estado del trabajo.");

      const scanned = Number(data.progress?.cases_scanned || 0);
      const pages = Number(data.progress?.pages_processed || 0);
      const batches = Number(data.progress?.batches_processed || 0);
      const geo = data.geospatial || {};
      const progress = document.getElementById("ai-job-progress");
      if (progress) {
        progress.textContent =
          "Expedientes procesados: " + scanned +
          " · Páginas: " + pages +
          " · Lotes: " + batches +
          " · GPS válidos: " + Number(geo.cases_with_coordinates || 0) +
          " · Pares a menos de 5 km: " + Number(geo.pairs_within_5km || 0);
      }

      if (data.status === "completed") {
        const answer = document.getElementById("ai-job-answer");
        if (answer) answer.textContent = String(data.answer || "El trabajo terminó sin una respuesta textual.");
        setRenouAIJobStatus("Análisis completo. Se recorrió todo el snapshot del alcance " + (data.scope === "research" ? "de investigador activo." : "público publicado."));
        renouAIJobState = null;
        break;
      }
      if (data.status === "failed") {
        setRenouAIJobStatus("El trabajo terminó con error: " + String(data.error_code || "error no especificado"), true);
        renouAIJobState = null;
        break;
      }

      setRenouAIJobStatus(
        "Análisis en segundo plano: " + String(data.status) +
        ". Se actualizará el progreso automáticamente."
      );
      await new Promise((resolve) => setTimeout(resolve, 60000));
    }
  } catch (error) {
    if (!renouAIJobState) return;
    setRenouAIJobStatus(
      "Se interrumpió la consulta de estado: " + (error?.message || "error desconocido") +
      ". El trabajo puede continuar; usá REANUDAR SEGUIMIENTO.",
      true,
    );
  } finally {
    renouAIJobPolling = false;
    updateRenouAIJobButtons();
  }
}
