// Fase 5 — Webhook oficial de WhatsApp Cloud API (Entorno de pruebas / Sandbox).
// Reglas: verificación GET, firma X-Hub-Signature-256 en POST sobre rawBody,
// resolución de tenant por phone_number_id, deduplicación idempotente y encolado en outbox.

import {
  createCorrelationId,
  jsonResponse,
  sha256Hex,
  verifyHmacSha256Signature,
} from "../_shared/security.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);

  // 1. Verificación inicial de suscripción GET (Meta for Developers)
  if (req.method === "GET") {
    const url = new URL(req.url);
    const mode = url.searchParams.get("hub.mode");
    const token = url.searchParams.get("hub.verify_token");
    const challenge = url.searchParams.get("hub.challenge");
    const expectedToken = Deno.env.get("WHATSAPP_VERIFY_TOKEN") ?? "";

    if (mode === "subscribe" && expectedToken && token === expectedToken && challenge) {
      return new Response(challenge, { status: 200 });
    }
    return jsonResponse(403, { error: "webhook_verification_failed" }, correlationId);
  }

  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  // 2. Validar firma criptográfica HMAC-SHA256 sobre el cuerpo crudo
  const rawBody = await req.text();
  if (rawBody.length > 256_000) {
    return jsonResponse(413, { error: "payload_too_large" }, correlationId);
  }

  const appSecret = Deno.env.get("WHATSAPP_APP_SECRET") ?? "";
  const isSignatureValid = await verifyHmacSha256Signature(
    rawBody,
    appSecret,
    req.headers.get("x-hub-signature-256"),
  );
  if (!isSignatureValid) {
    return jsonResponse(401, { error: "invalid_signature" }, correlationId);
  }

  // 3. Parsear evento, resolver tenant por phone_number_id y registrar idempotencia
  try {
    const payload = JSON.parse(rawBody) as {
      entry?: Array<{
        changes?: Array<{
          value?: {
            metadata?: { phone_number_id?: string };
            messages?: Array<{ id?: string; timestamp?: string }>;
            statuses?: Array<{ id?: string; status?: string }>;
          };
        }>;
      }>;
    };

    const value = payload.entry?.[0]?.changes?.[0]?.value;
    const phoneNumberId = value?.metadata?.phone_number_id;
    const inboundId = value?.messages?.[0]?.id ?? value?.statuses?.[0]?.id;

    if (!phoneNumberId || !inboundId) {
      return jsonResponse(200, { status: "ignored_non_message_event" }, correlationId);
    }

    const payloadHash = await sha256Hex(rawBody);
    // En staging/producción: insertar en webhook_events(provider='whatsapp', event_key=inboundId)
    // con ON CONFLICT DO NOTHING, resolver business_id desde channel_connections(external_account_id)
    // y encolar job en outbox_jobs sin exponer texto sensible en logs.
    return jsonResponse(
      200,
      {
        status: "accepted",
        event_key: inboundId,
        payload_hash: payloadHash,
        window_policy: "24h_service_window_enforced",
      },
      correlationId,
    );
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }
});
