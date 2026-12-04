import { containsLikelyPersonalData, extractBearerToken, resolveAccessScope, resolveCasesUserId, sanitizeGeographicText } from "./privacy.ts";

Deno.test("free text blocks common personal identifiers", () => {
  const blocked = [
    "Contactar a juan@example.com",
    "Llamar al 099 123 456",
    "Teléfono +598 99 123 456",
    "Cédula 4.567.890-1",
    "Testigo: Juan Pérez",
    "El denunciante llamado Juan Pérez",
    "La señora María López",
  ];
  for (const value of blocked) {
    if (!containsLikelyPersonalData(value)) throw new Error(`Debió bloquear: ${value}`);
  }
});

Deno.test("GPS coordinates with more than six decimals are not mistaken for phone numbers", () => {
  const question = "¿Hay avistamientos cerca de -34.905812345678, -56.191347891234?";
  if (containsLikelyPersonalData(question)) throw new Error("Las coordenadas GPS no son datos personales");
});

Deno.test("free text preserves ordinary case questions and descriptive phrases", () => {
  const allowed = [
    "¿Qué vio el testigo de luz en Canelones?",
    "La persona observó una esfera sobre el río",
    "El testigo visual describió una luz",
    "El investigador de RENOU clasificó el caso",
    "¿Hay casos cerca de Montevideo?",
    "¿Qué pasó el 2026-11-13?",
    "Analiza el caso RENOU-2026-000001",
  ];
  for (const value of allowed) {
    if (containsLikelyPersonalData(value)) throw new Error(`No debió bloquear: ${value}`);
  }
});

Deno.test("geographic sanitization preserves street numbers, routes, dates and coordinates", () => {
  const value = "Av. 18 de Julio 1234, Ruta 8 km 42.5, coordenadas -34.905812, -56.191347, fecha 2026-11-13";
  const sanitized = sanitizeGeographicText(value);
  if (sanitized !== value) throw new Error(`Se alteró información geográfica: ${sanitized}`);
});

Deno.test("geographic sanitization removes explicit contact details but preserves location numbers", () => {
  const value = "Ruta 8 km 42, teléfono 099 123 456, contacto juan@example.com, CI 4.567.890-1";
  const sanitized = sanitizeGeographicText(value);
  if (!sanitized.includes("Ruta 8 km 42")) throw new Error("Se eliminó una referencia geográfica");
  if (/099 123 456|@|4\.567\.890-1/.test(sanitized)) throw new Error(`Quedó un dato personal: ${sanitized}`);
});

Deno.test("geographic sanitization removes explicitly labeled witness names", () => {
  const value = "Avistamiento en Ruta 8 km 42. Testigo: Juan Pérez. Objeto luminoso al norte.";
  const sanitized = sanitizeGeographicText(value);
  if (sanitized.includes("Juan Pérez")) throw new Error("No se eliminó el nombre explícito del testigo");
  if (!sanitized.includes("Ruta 8 km 42")) throw new Error("Se perdió la ubicación del fenómeno");
});

Deno.test("geographic sanitization removes names with honorifics but keeps the incident narrative", () => {
  const value = "Los testigos la Sra. Natalia Guerra y el Sr. Jorge Méndez vieron una luz sobre Ruta 8 km 42.";
  const sanitized = sanitizeGeographicText(value);
  if (sanitized.includes("Natalia Guerra") || sanitized.includes("Jorge Méndez")) throw new Error("Se conservaron nombres identificables");
  if (!sanitized.includes("Ruta 8 km 42") || !sanitized.includes("vieron una luz")) throw new Error("Se eliminó información del fenómeno o su ubicación");
});

Deno.test("geographic sanitization does not silently truncate long public descriptions", () => {
  const longText = "Descripción pública del fenómeno. ".repeat(300);
  const expected = longText.trim().replace(/\s+/g, " ");
  if (sanitizeGeographicText(longText) !== expected) throw new Error("Se truncó una descripción pública");
});

Deno.test("geographic sanitization enforces only the explicit safety length cap", () => {
  const sanitized = sanitizeGeographicText("Canelones ".repeat(500), 40);
  if (sanitized.length > 40) throw new Error("No se respetó el límite solicitado");
});

Deno.test("only active investigators receive research scope", () => {
  if (resolveAccessScope(true) !== "research") throw new Error("Investigador activo debe recibir alcance research");
  if (resolveAccessScope(false) !== "public") throw new Error("Usuario sin ficha activa debe conservar alcance público");
});

Deno.test("public scope never passes a non-investigator ID to the privileged cases RPC", () => {
  if (resolveCasesUserId("public", "user-123") !== null) throw new Error("El alcance público debe enviar p_user_id null");
  if (resolveCasesUserId("research", "investigator-123") !== "investigator-123") throw new Error("El investigador activo debe conservar su ID");
  if (resolveCasesUserId("research", null) !== null) throw new Error("No debe inventarse un ID de investigador");
});

Deno.test("Bearer parser accepts valid authorization headers and rejects malformed ones", () => {
  const token = "eyJhbGciOiJIUzI1NiJ9.test.signature";
  if (extractBearerToken("Bearer " + token) !== token) throw new Error("Debe aceptar Bearer con un espacio");
  if (extractBearerToken("bearer   " + token) !== token) throw new Error("Debe aceptar esquema case-insensitive y espacios múltiples");
  for (const header of ["", "Bearer", "Bearer\\\\s+" + token, "Basic " + token, "Bearer "]) {
    if (extractBearerToken(header) !== null) throw new Error("Debe rechazar encabezado inválido");
  }
});
