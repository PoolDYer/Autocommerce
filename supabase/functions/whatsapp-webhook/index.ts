// Webhook oficial de WhatsApp Cloud API (Producción / Staging).
// Reglas:
// - Verificación GET (hub.verify_token).
// - Firma HMAC-SHA256 X-Hub-Signature-256 obligatoria sobre rawBody (fail-closed).
// - Procesa todos los lotes entry/changes/messages/statuses con idempotencia en webhook_events.
// - Resuelve tenant por phone_number_id en channel_connections.
// - Ejecuta motor determinista P0 con cuota atómica y encola respuesta en outbox_jobs.

import {
  createCorrelationId,
  jsonResponse,
  sha256Hex,
  verifyHmacSha256Signature,
} from "../_shared/security.ts";
import {
  createServiceClient,
  enqueueOutboxJob,
  recordWebhookIdempotency,
} from "../_shared/supabase.ts";
import { evaluateInboundMessage } from "../_shared/automation.ts";

interface WhatsAppWebhookPayload {
  entry?: Array<{
    changes?: Array<{
      value?: {
        metadata?: { phone_number_id?: string };
        contacts?: Array<{ wa_id?: string; profile?: { name?: string } }>;
        messages?: Array<{
          id?: string;
          from?: string;
          timestamp?: string;
          type?: string;
          text?: { body?: string };
        }>;
        statuses?: Array<{ id?: string; status?: string; timestamp?: string }>;
      };
    }>;
  }>;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);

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

  const rawBody = await req.text();
  if (rawBody.length > 256_000) {
    return jsonResponse(413, { error: "payload_too_large" }, correlationId);
  }

  const appSecret = Deno.env.get("WHATSAPP_APP_SECRET") ?? "";
  if (!appSecret) {
    return jsonResponse(503, { error: "whatsapp_webhook_not_configured" }, correlationId);
  }

  const isSignatureValid = await verifyHmacSha256Signature(
    rawBody,
    appSecret,
    req.headers.get("x-hub-signature-256"),
  );
  if (!isSignatureValid) {
    return jsonResponse(401, { error: "invalid_signature" }, correlationId);
  }

  let payload: WhatsAppWebhookPayload;
  try {
    payload = JSON.parse(rawBody) as WhatsAppWebhookPayload;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const payloadHash = await sha256Hex(rawBody);
    let accepted = 0;
    let duplicates = 0;

    for (const entry of payload.entry ?? []) {
      for (const change of entry.changes ?? []) {
        const value = change.value;
        const phoneNumberId = value?.metadata?.phone_number_id;
        if (!phoneNumberId) continue;

        const { data: conn } = await supabase
          .from("channel_connections")
          .select("id, business_id, status")
          .eq("channel_type", "whatsapp")
          .eq("external_account_id", phoneNumberId)
          .eq("status", "connected")
          .maybeSingle();

        if (!conn) continue;

        for (const msg of value?.messages ?? []) {
          if (!msg.id || !msg.from) continue;

          const { isDuplicate } = await recordWebhookIdempotency(supabase, {
            provider: "whatsapp",
            eventKey: msg.id,
            payloadHash,
            connectionId: conn.id,
          });
          if (isDuplicate) {
            duplicates++;
            continue;
          }

          const contactName =
            value?.contacts?.find((c) => c.wa_id === msg.from)?.profile?.name ??
            `Cliente ${msg.from.slice(-4)}`;
          const inboundBody =
            msg.type === "text"
              ? (msg.text?.body ?? "").trim()
              : `[Adjunto tipo: ${msg.type ?? "desconocido"}]`;

          // Upsert cliente
          const { data: customer, error: custErr } = await supabase
            .from("customers")
            .upsert(
              {
                business_id: conn.business_id,
                channel_user_id: msg.from,
                name: contactName,
                phone: msg.from,
              },
              { onConflict: "business_id,channel_user_id" },
            )
            .select("id")
            .single();
          if (custErr) throw custErr;

          // Buscar o crear conversación activa
          const { data: existingConv } = await supabase
            .from("conversations")
            .select("id, state")
            .eq("business_id", conn.business_id)
            .eq("customer_id", customer.id)
            .neq("state", "closed")
            .order("last_message_at", { ascending: false })
            .limit(1)
            .maybeSingle();

          const nowIso = new Date().toISOString();
          const windowExpiresIso = new Date(Date.now() + 24 * 3600 * 1000).toISOString();

          let conversationId: string;
          let conversationState: string;

          if (existingConv) {
            conversationId = existingConv.id;
            conversationState = existingConv.state;
            await supabase
              .from("conversations")
              .update({
                last_message_at: nowIso,
                window_expires_at: windowExpiresIso,
              })
              .eq("id", conversationId);
          } else {
            const { data: createdConv, error: convErr } = await supabase
              .from("conversations")
              .insert({
                business_id: conn.business_id,
                customer_id: customer.id,
                connection_id: conn.id,
                state: "bot_active",
                last_message_at: nowIso,
                window_expires_at: windowExpiresIso,
              })
              .select("id, state")
              .single();
            if (convErr) throw convErr;
            conversationId = createdConv.id;
            conversationState = createdConv.state;
          }

          // Persistir mensaje entrante
          await supabase.from("messages").insert({
            business_id: conn.business_id,
            conversation_id: conversationId,
            direction: "inbound",
            body: inboundBody,
            external_message_id: msg.id,
            metadata: { type: msg.type ?? "text" },
          });

          // Si el bot está activo, evaluar respuesta automática con cuota atómica
          if (conversationState === "bot_active") {
            const [{ data: biz }, { data: products }, { data: faqs }, { data: limits }] =
              await Promise.all([
                supabase
                  .from("businesses")
                  .select("name, settings")
                  .eq("id", conn.business_id)
                  .single(),
                supabase
                  .from("products")
                  .select("id, name, price_minor, available")
                  .eq("business_id", conn.business_id)
                  .eq("active", true),
                supabase
                  .from("business_faqs")
                  .select("question, answer")
                  .eq("business_id", conn.business_id)
                  .eq("active", true),
                supabase.rpc("get_business_plan_limits", {
                  p_business_id: conn.business_id,
                }),
              ]);

            const settings = (biz?.settings ?? {}) as Record<string, unknown>;
            const automation = (settings.automation ?? {}) as Record<string, unknown>;
            const isEnabled = automation.enabled !== false;

            if (isEnabled) {
              const periodKey = new Date().toISOString().slice(0, 7);
              const maxAutoReplies = Number(
                (limits as Record<string, unknown> | null)?.max_auto_replies_month ?? 100,
              );
              const { error: quotaErr } = await supabase.rpc("increment_usage_counter", {
                p_business_id: conn.business_id,
                p_metric: "auto_replies",
                p_period_key: periodKey,
                p_limit: maxAutoReplies,
              });

              if (!quotaErr) {
                const decision = evaluateInboundMessage({
                  inboundText: inboundBody,
                  businessName: biz?.name ?? "Inbly",
                  address: String(settings.address ?? ""),
                  hoursLabel: "Lunes a Domingo 09:00 - 21:00",
                  welcomeMessage: String(
                    automation.welcome_message ??
                      `¡Hola! Bienvenido a ${biz?.name ?? "nuestra tienda"}.`,
                  ),
                  products: (products ?? []) as Array<{
                    id: string;
                    name: string;
                    price_minor: number;
                    available: boolean;
                  }>,
                  faqs: (faqs ?? []) as Array<{ question: string; answer: string }>,
                });

                if (decision.requiresHumanHandoff) {
                  await supabase
                    .from("conversations")
                    .update({ state: "human_handoff" })
                    .eq("id", conversationId);

                  await enqueueOutboxJob(supabase, {
                    businessId: conn.business_id,
                    type: "push_fcm",
                    idempotencyKey: `push-handoff-${msg.id}`,
                    payload: {
                      event_type: "handoff_required",
                      entity_code: conversationId.slice(0, 8),
                    },
                  });
                }

                await enqueueOutboxJob(supabase, {
                  businessId: conn.business_id,
                  type: "whatsapp_send",
                  idempotencyKey: `wa-reply-${msg.id}`,
                  payload: {
                    conversation_id: conversationId,
                    phone_number_id: phoneNumberId,
                    to: msg.from,
                    body: decision.replyText,
                    direction: "outbound_bot",
                  },
                });
              } else {
                // Cuota agotada -> derivar a operador sin perder el mensaje
                await supabase
                  .from("conversations")
                  .update({ state: "human_handoff" })
                  .eq("id", conversationId);
              }
            }
          }

          await supabase
            .from("webhook_events")
            .update({ state: "processed" })
            .eq("provider", "whatsapp")
            .eq("event_key", msg.id);

          accepted++;
        }

        for (const st of value?.statuses ?? []) {
          if (!st.id || !st.status) continue;
          const eventKey = `${st.id}:${st.status}`;
          const { isDuplicate } = await recordWebhookIdempotency(supabase, {
            provider: "whatsapp",
            eventKey,
            payloadHash,
            connectionId: conn.id,
          });
          if (!isDuplicate) {
            await supabase
              .from("webhook_events")
              .update({ state: "processed" })
              .eq("provider", "whatsapp")
              .eq("event_key", eventKey);
            accepted++;
          } else {
            duplicates++;
          }
        }
      }
    }

    return jsonResponse(
      200,
      {
        status: "ok",
        accepted,
        duplicates,
        window_policy: "24h_service_window_enforced",
      },
      correlationId,
    );
  } catch (err) {
    console.error("whatsapp_webhook_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_webhook_error" }, correlationId);
  }
});
