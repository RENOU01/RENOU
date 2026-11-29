import { sanitizeCaseForAi } from "./case_sanitizer.ts";

Deno.test("Sanitizer preserves phenomenon address and exact GPS precision", () => {
  const gps = "-34.901234567890123";
  const result = sanitizeCaseForAi({
    id: "RENOU-2026-000001",
    direccion_avistamiento: "Av. 18 de Julio 1234, Montevideo",
    latitud: gps,
    longitud: "-56.123456789012345",
    descripcion: "Luz sobre la ruta 8, altura km 31",
  });
  if (result.direccion_avistamiento !== "Av. 18 de Julio 1234, Montevideo") {
    throw new Error("No debe eliminar direcciones del fenómeno");
  }
  if (result.latitud !== gps || result.longitud !== "-56.123456789012345") {
    throw new Error("No debe redondear ni alterar GPS");
  }
  if (result.descripcion !== "Luz sobre la ruta 8, altura km 31") {
    throw new Error("No debe eliminar referencias geográficas");
  }
});

Deno.test("Sanitizer removes identified contact details from free text", () => {
  const result = sanitizeCaseForAi({
    descripcion: "Avistamiento junto a calle 25. Teléfono: 099 123 456. Correo: test@example.com",
  });
  if (String(result.descripcion).includes("test@example.com") || String(result.descripcion).includes("099 123 456")) {
    throw new Error("Debe retirar contactos personales identificados");
  }
  if (!String(result.descripcion).includes("calle 25")) {
    throw new Error("Debe conservar números de calles");
  }
});
