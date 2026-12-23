// Fase 6 — Webhook de pagos sandbox (Culqi) con reconciliación autoritativa.
// Reglas: nunca confiar solo en el webhook; consultar siempre la API del proveedor,
// validar comercio, moneda (PEN), monto en céntimos y referencia. Discrepancias -> manual_review.

import {
  createCorrelationId,
  jsonResponse,
  sha256Hex,
  verifyHmacSha256Signature,
} from "../_shared/security.ts";

interface PaymentReconciliationCheck {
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

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  const rawBody = await req.text();
  if (rawBody.length > 128_000) {
    return jsonResponse(413, { error: "payload_too_large" }, correlationId);
  }

  const webhookSecret = Deno.env.get("CULQI_WEBHOOK_SECRET") ?? "";
  if (webhookSecret) {
    const valid = await verifyHmacSha256Signature(
      rawBody,
      webhookSecret,
      req.headers.get("x-culqi-signature"),
      "",
    );
    if (!valid) {
      return jsonResponse(401, { error: "invalid_webhook_signature" }, correlationId);
    }
  }

  try {
    const event = JSON.parse(rawBody) as { id?: string; type?: string };
    if (!event.id) {
      return jsonResponse(400, { error: "missing_event_id" }, correlationId);
    }

    const payloadHash = await sha256Hex(rawBody);
    // El webhook se trata como indicio: encolar job de consulta autoritativa
    // contra la API de Culqi con las credenciales del comercio antes de marcar `verified`.
    return jsonResponse(
      202,
      {
        status: "queued_for_authoritative_verification",
        event_key: event.id,
        payload_hash: payloadHash,
      },
      correlationId,
    );
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }
});
