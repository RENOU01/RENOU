// Filtros preventivos de privacidad para RENOU AI.
// Los campos geográficos describen el fenómeno y deben conservar calles, números y referencias.
// No garantizan detectar todos los nombres propios ni toda la información personal.

function normalize(value: unknown): string {
  if (value === null || value === undefined) return "";
  if (Array.isArray(value)) return value.map(normalize).join(" ");
  if (typeof value === "object") return JSON.stringify(value);
  return String(value);
}

export function sanitizeGeographicText(value: unknown, maxLength = Number.MAX_SAFE_INTEGER): string {
  return normalize(value)
    .normalize("NFC")
    .replace(/[\r\n\t]+/g, " ")
    .replace(/\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/gi, "[dato personal omitido]")
    // Solo elimina teléfonos/documentos cuando están identificados expresamente como tales.
    // No elimina números sueltos: pueden ser números de puerta, rutas, padrones o referencias.
    .replace(/\b(?:tel[eé]fono|celular|m[oó]vil|contacto|llamar al)\s*[:：#-]?\s*\+?[0-9][0-9 .()/-]{5,}[0-9]/gi, "[dato personal omitido]")
    .replace(/\b(?:c[eé]dula|documento|CI)\s*[:：#-]?\s*\d{1,2}\.?\d{3}\.?\d{3}-?\d\b/gi, "[dato personal omitido]")
    .replace(/\b(?:testigo|denunciante|reportante|persona de contacto|nombre(?: y apellido)?)\s*[:：-]\s*(?:llamado\s+|de nombre\s+)?[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+){0,2}/giu, "[dato personal omitido]")
    .replace(/\b(?:Sr\.?|Sra\.?|Señor|Señora|Dr\.?|Dra\.?|Lic\.?|Prof\.?)\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+){0,2}/gu, "[persona omitida]")
    .replace(/\b(?:testigos?|denunciantes?|reportantes?|investigadores?)\s+(?:(?:llamado|de nombre|identificado como)\s+)?[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+){0,2}/giu, "[persona omitida]")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, maxLength);
}

export function containsLikelyPersonalData(value: string): boolean {
  const email = /\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/i;
  const phone = /(?<![A-Z0-9.-])(?:\+\d{1,3}[\s().-]?)?(?:\d{2,4}[\s().-]){1,3}\d{3,4}(?![A-Z0-9.-])|\b\d{8,15}\b/;
  const uruguayId = /\b\d{1,2}\.?\d{3}\.?\d{3}-?\d\b/;
  const identifiedPerson = /\b(?:[Tt]estigo|[Dd]enunciante|[Rr]eportante|[Ii]nvestigador(?:a)?|[Ss]eñor|[Ss]eñora|[Ss]r\.?|[Ss]ra\.?)(?:\s*[:：]\s*(?:(?:llamado|de nombre|identificado como)\s+)?[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+){0,2}|\s+(?:(?:llamado|de nombre|identificado como)\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+){0,2}|[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+(?:\s+[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+)?))\b/u;
  // Los decimales GPS largos no son teléfonos: se excluyen solo del detector,
  // nunca del contenido enviado a RENOU AI.
  const withoutGpsDecimals = value.replace(/(?<![\d.])[+-]?\d{1,3}\.\d{6,}(?!\d)/g, " ");
  return email.test(withoutGpsDecimals) || phone.test(withoutGpsDecimals) ||
    uruguayId.test(withoutGpsDecimals) || identifiedPerson.test(withoutGpsDecimals);
}

export function resolveAccessScope(isActiveInvestigator: boolean): "public" | "research" {
  return isActiveInvestigator ? "research" : "public";
}

export function resolveCasesUserId(scope: "public" | "research", userId: string | null): string | null {
  return scope === "research" ? userId : null;
}

export function extractBearerToken(header: string): string | null {
  const match = header.match(/^Bearer\s+(.+)$/i);
  return match?.[1]?.trim() || null;
}
