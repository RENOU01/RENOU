import { sanitizeGeographicText } from "./privacy.ts";

export function sanitizeCaseForAi<T extends Record<string, unknown>>(row: T): T {
  const clean = (value: unknown): unknown => {
    if (typeof value === "string") return sanitizeGeographicText(value);
    if (Array.isArray(value)) return value.map(clean);
    if (value && typeof value === "object") {
      return Object.fromEntries(Object.entries(value as Record<string, unknown>).map(([key, item]) => [key, clean(item)]));
    }
    return value;
  };
  return clean(row) as T;
}
