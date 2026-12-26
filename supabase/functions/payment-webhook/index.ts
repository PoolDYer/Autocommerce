// Webhook de pagos (Culqi) con reconciliación autoritativa.
// Reglas:
// - Fail-closed si CULQI_WEBHOOK_SECRET no está configurado.
// - Validar firma HMAC-SHA256 sobre rawBody.
// - Deduplicar en webhook_events(provider='culqi', event_key).
// - Nunca confiar solo en el payload del webhook: encolar consulta autoritativa
//   en outbox_jobs para verificar estado, moneda PEN, monto exacto y referencia contra la API de Culqi.

import {
  createCorrelationId,
  evaluatePaymentReconciliation,
  jsonResponse,
  sha256Hex,
  verifyHmacSha256Signature,
} from "../_shared/security.ts";
export { evaluatePaymentReconciliation };
import {
  createServiceClient,
  enqueueOutboxJob,
  recordWebhookIdempotency,
} from "../_shared/supabase.ts";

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
  if (!webhookSecret) {
    return jsonResponse(503, { error: "payment_webhook_not_configured" }, correlationId);
  }

  const valid = await verifyHmacSha256Signature(
    rawBody,
    webhookSecret,
    req.headers.get("x-culqi-signature"),
    "",
  );
  if (!valid) {
    return jsonResponse(401, { error: "invalid_webhook_signature" }, correlationId);
  }

  let event: {
    id?: string;
    type?: string;
    data?: { id?: string; order_number?: string; metadata?: { order_id?: string } };
  };
  try {
    event = JSON.parse(rawBody);
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!event.id) {
    return jsonResponse(400, { error: "missing_event_id" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const payloadHash = await sha256Hex(rawBody);

    const { isDuplicate } = await recordWebhookIdempotency(supabase, {
      provider: "culqi",
      eventKey: event.id,
      payloadHash,
    });
    if (isDuplicate) {
      return jsonResponse(200, { status: "duplicate_ignored", event_key: event.id }, correlationId);
    }

    const providerObjectId = event.data?.id ?? "";
    const externalReference = event.data?.order_number ?? providerObjectId;

    const { data: attempt } = await supabase
      .from("payment_attempts")
      .select("id, business_id, order_id, external_reference")
      .or(
        externalReference
          ? `external_reference.eq.${externalReference},order_id.eq.${event.data?.metadata?.order_id ?? "00000000-0000-0000-0000-000000000000"}`
          : `order_id.eq.${event.data?.metadata?.order_id ?? "00000000-0000-0000-0000-000000000000"}`,
      )
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (!attempt) {
      await supabase
        .from("webhook_events")
        .update({ state: "ignored" })
        .eq("provider", "culqi")
        .eq("event_key", event.id);
      return jsonResponse(200, { status: "ignored_unknown_reference" }, correlationId);
    }

    await enqueueOutboxJob(supabase, {
      businessId: attempt.business_id,
      type: "culqi_reconcile",
      idempotencyKey: `culqi-reconcile-${event.id}`,
      payload: {
        payment_attempt_id: attempt.id,
        order_id: attempt.order_id,
        provider_object_id: providerObjectId || attempt.external_reference,
        event_type: event.type ?? "unknown",
      },
    });

    await supabase
      .from("webhook_events")
      .update({ state: "processed" })
      .eq("provider", "culqi")
      .eq("event_key", event.id);

    return jsonResponse(
      202,
      {
        status: "queued_for_authoritative_verification",
        event_key: event.id,
        payload_hash: payloadHash,
      },
      correlationId,
    );
  } catch (err) {
    console.error("payment_webhook_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_payment_webhook_error" }, correlationId);
  }
});
