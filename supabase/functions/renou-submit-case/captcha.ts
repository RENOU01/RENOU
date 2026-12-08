export type Fetcher = typeof fetch;

export async function verifyHCaptcha(
  token: string,
  secret: string,
  sitekey: string,
  fetcher: Fetcher = fetch,
): Promise<boolean> {
  if (!token || token.trim().length < 10 || token.length > 8192) return false;
  if (!secret || !sitekey) return false;

  const form = new URLSearchParams({
    secret,
    response: token,
    sitekey,
  });

  try {
    const response = await fetcher("https://api.hcaptcha.com/siteverify", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form.toString(),
      signal: AbortSignal.timeout(8000),
    });
    if (!response.ok) return false;
    const result = await response.json().catch(() => null);
    return result?.success === true;
  } catch {
    return false;
  }
}
