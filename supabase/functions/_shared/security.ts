// Utilidades compartidas de seguridad para Supabase Edge Functions (Deno/TS).
// Reglas: sin secretos hardcodeados, sin stack traces al cliente, correlation_id obligatorio.

export function createCorrelationId(req: Request): string {
  return req.headers.get("x-correlation-id")?.trim() || crypto.randomUUID();
}

export function jsonResponse(
  status: number,
  body: Record<string, unknown>,
  correlationId: string,
): Response {
  return new Response(
    JSON.stringify({ ...body, correlation_id: correlationId }),
    {
      status,
      headers: {
        "content-type": "application/json; charset=utf-8",
        "x-correlation-id": correlationId,
      },
    },
  );
}

export async function sha256Hex(rawBody: string): Promise<string> {
  const data = new TextEncoder().encode(rawBody);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

export function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

export async function verifyHmacSha256Signature(
  rawBody: string,
  secret: string,
  signatureHeader: string | null,
  prefix = "sha256=",
): Promise<boolean> {
  if (!secret || !signatureHeader || !signatureHeader.startsWith(prefix)) {
    return false;
  }

  const providedHex = signatureHeader.slice(prefix.length).toLowerCase();
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signatureBuffer = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(rawBody),
  );
  const expectedHex = Array.from(new Uint8Array(signatureBuffer))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");

  return timingSafeEqual(expectedHex, providedHex);
}

export function computeExponentialBackoffSeconds(attempts: number): number {
  const base = Math.min(Math.max(attempts, 1), 6);
  return Math.min(30 * Math.pow(2, base - 1), 1800);
}

export interface PaymentReconciliationCheck {
  expectedAmountMinor: number;
  providerAmountMinor: number;
  expectedCurrency: string;
  providerCurrency: string;
  expectedReference: string;
  providerReference: string;
  providerStatus: string;
}

export function evaluatePaymentReconciliation(
  check: PaymentReconciliationCheck,
): "verified" | "manual_review" | "expired" | "failed" {
  if (check.providerStatus === "expired") return "expired";
  if (check.providerStatus === "failed") return "failed";

  const exactMatch =
    check.providerStatus === "paid" &&
    check.expectedAmountMinor === check.providerAmountMinor &&
    check.expectedCurrency === check.providerCurrency &&
    check.expectedReference === check.providerReference;

  return exactMatch ? "verified" : "manual_review";
}
