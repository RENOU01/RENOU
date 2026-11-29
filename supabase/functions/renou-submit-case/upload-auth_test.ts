import { signedUploadToken, validUploadToken } from "./upload-auth.ts";

Deno.test("signed upload token is scoped to the case and expires after 24 hours", async () => {
  const secret = "test-service-role-secret";
  const now = 1_800_000_000_000;
  const token = await signedUploadToken("RENOU-2026-000001", now, secret);
  if (!await validUploadToken("RENOU-2026-000001", token, secret, now + 1000)) {
    throw new Error("Debe aceptar token válido para su caso");
  }
  if (await validUploadToken("RENOU-2026-000002", token, secret, now + 1000)) {
    throw new Error("No debe aceptar token para otro caso");
  }
  if (await validUploadToken("RENOU-2026-000001", token, "other-secret", now + 1000)) {
    throw new Error("No debe aceptar firma con otro secreto");
  }
  if (await validUploadToken("RENOU-2026-000001", token, secret, now + 24 * 60 * 60 * 1000 + 1)) {
    throw new Error("No debe aceptar token vencido");
  }
  if (await validUploadToken("RENOU-2026-000001", "v1.0.invalid", secret, now)) {
    throw new Error("No debe aceptar firma alterada");
  }
});
