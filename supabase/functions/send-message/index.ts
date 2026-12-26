// Envío autorizado de mensaje manual por operador/propietario respetando ventana 24h
// y pausando automáticamente el bot (human_handoff).

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";
import {
  createServiceClient,
  enqueueOutboxJob,
  requireTenantMembership,
} from "../_shared/supabase.ts";

interface SendMessageRequest {
  business_id?: string;
  conversation_id?: string;
  body?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let payload: SendMessageRequest;
  try {
    payload = (await req.json()) as SendMessageRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  const businessId = payload.business_id?.trim() ?? "";
  const conversationId = payload.conversation_id?.trim() ?? "";
  const body = payload.body?.trim() ?? "";
  if (!businessId || !conversationId || !body || body.length > 4096) {
    return jsonResponse(400, { error: "invalid_message_payload" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const auth = await requireTenantMembership(req, supabase, businessId, false);
    if (!auth) {
      return jsonResponse(403, { error: "forbidden_tenant" }, correlationId);
    }

    const { data: conv } = await supabase
      .from("conversations")
      .select("id, customer_id, connection_id, window_expires_at, customers(phone, channel_user_id), channel_connections(external_account_id)")
      .eq("id", conversationId)
      .eq("business_id", businessId)
      .maybeSingle();

    if (!conv) {
      return jsonResponse(404, { error: "conversation_not_found" }, correlationId);
    }

    if (conv.window_expires_at && new Date(conv.window_expires_at).getTime() < Date.now()) {
      return jsonResponse(422, { error: "whatsapp_24h_window_expired" }, correlationId);
    }

    const idempotencyKey =
      req.headers.get("idempotency-key")?.trim() ||
      `op-msg-${conversationId}-${crypto.randomUUID()}`;

    await supabase
      .from("conversations")
      .update({
        state: "human_handoff",
        last_message_at: new Date().toISOString(),
      })
      .eq("id", conversationId);

    const customer = conv.customers as { phone?: string; channel_user_id?: string } | null;
    const connection = conv.channel_connections as { external_account_id?: string } | null;

    if (connection?.external_account_id && (customer?.phone || customer?.channel_user_id)) {
      await enqueueOutboxJob(supabase, {
        businessId,
        type: "whatsapp_send",
        idempotencyKey,
        payload: {
          conversation_id: conversationId,
          phone_number_id: connection.external_account_id,
          to: customer.phone ?? customer.channel_user_id,
          body,
          direction: "outbound_operator",
        },
      });
    } else {
      await supabase.from("messages").insert({
        business_id: businessId,
        conversation_id: conversationId,
        direction: "outbound_operator",
        body,
      });
    }

    return jsonResponse(202, { status: "queued", idempotency_key: idempotencyKey }, correlationId);
  } catch (err) {
    console.error("send_message_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_send_message_error" }, correlationId);
  }
});
