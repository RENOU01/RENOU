export async function signedUploadToken(caseId: string, issuedAt: number, secret: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const data = new TextEncoder().encode(`${caseId}:${issuedAt}`);
  const signature = new Uint8Array(await crypto.subtle.sign("HMAC", key, data));
  const hex = Array.from(signature, (byte) => byte.toString(16).padStart(2, "0")).join("");
  return `v1.${issuedAt}.${hex}`;
}

export async function validUploadToken(caseId: string, token: string, secret: string, now = Date.now()): Promise<boolean> {
  const parts = token.split(".");
  if (parts.length !== 3 || parts[0] !== "v1") return false;
  const issuedAt = Number(parts[1]);
  if (!Number.isSafeInteger(issuedAt) || now - issuedAt > 24 * 60 * 60 * 1000 ||
      issuedAt > now + 60_000) return false;
  const expected = await signedUploadToken(caseId, issuedAt, secret);
  const a = new TextEncoder().encode(expected);
  const b = new TextEncoder().encode(token);
  if (a.length !== b.length) return false;
  let mismatch = 0;
  for (let i = 0; i < a.length; i++) mismatch |= a[i] ^ b[i];
  return mismatch === 0;
}
