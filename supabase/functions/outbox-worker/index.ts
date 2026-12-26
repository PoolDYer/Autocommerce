// Worker de Outbox con reclamo atómico (FOR UPDATE SKIP LOCKED),
// backoff exponencial, dead-letter, WhatsApp Cloud API, Culqi API y FCM HTTP v1 sanitizado.

import {
  computeExponentialBackoffSeconds,
  createCorrelationId,
  evaluatePaymentReconciliation,
  jsonResponse,
  timingSafeEqual,
} from "../_shared/security.ts";
import { createServiceClient, getGoogleAccessToken } from "../_shared/supabase.ts";

export interface SanitizedPushPayload {
  title: string;
  body: string;
  route: string;
}

export function buildSanitizedOperatorPush(
  eventType: "handoff_required" | "payment_verified" | "payment_manual_review",
  entityCode: string,
): SanitizedPushPayload {
  switch (eventType) {
    case "handoff_required":
      return {
        title: "Atención humana requerida",
        body: "Una conversación fue derivada a un operador.",
        route: "/conversaciones",
      };
    case "payment_verified":
      return {
        title: "Pago verificado",
        body: `El pedido ${entityCode} tiene confirmación de pago.`,
        route: "/pedidos",
      };
    case "payment_manual_review":
      return {
        title: "Cobro pendiente de revisión",
        body: `Revisa la conciliación del pedido ${entityCode}.`,
        route: "/pedidos",
      };
  }
}

interface OutboxJobRow {
  id: string;
  business_id: string;
  type: string;
  payload: Record<string, unknown>;
  attempts: number;
  max_attempts: number;
}

async function handleWhatsAppSend(
  supabase: ReturnType<typeof createServiceClient>,
  job: OutboxJobRow,
): Promise<void> {
  const accessToken = Deno.env.get("WHATSAPP_ACCESS_TOKEN") ?? "";
  if (!accessToken) throw new Error("missing_whatsapp_access_token");

  const conversationId = String(job.payload.conversation_id ?? "");
  const phoneNumberId = String(job.payload.phone_number_id ?? "");
  const to = String(job.payload.to ?? "");
  const body = String(job.payload.body ?? "");
  const direction = String(job.payload.direction ?? "outbound_bot");

  // Validar ventana de servicio de 24h
  if (conversationId) {
    const { data: conv } = await supabase
      .from("conversations")
      .select("window_expires_at")
      .eq("id", conversationId)
      .single();
    if (conv?.window_expires_at && new Date(conv.window_expires_at).getTime() < Date.now()) {
      throw new Error("whatsapp_24h_window_expired");
    }
  }

  const resp = await fetch(
    `https://graph.facebook.com/v21.0/${encodeURIComponent(phoneNumberId)}/messages`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${accessToken}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        recipient_type: "individual",
        to,
        type: "text",
        text: { body },
      }),
    },
  );
  if (!resp.ok) {
    throw new Error(`whatsapp_send_failed_${resp.status}`);
  }
  const respData = (await resp.json()) as { messages?: Array<{ id?: string }> };
  const waMessageId = respData.messages?.[0]?.id ?? null;

  if (conversationId) {
    await supabase.from("messages").insert({
      business_id: job.business_id,
      conversation_id: conversationId,
      direction,
      body,
      external_message_id: waMessageId,
    });
    await supabase
      .from("conversations")
      .update({ last_message_at: new Date().toISOString() })
      .eq("id", conversationId);
  }
}

async function handleCulqiReconcile(
  supabase: ReturnType<typeof createServiceClient>,
  job: OutboxJobRow,
): Promise<void> {
  const culqiPrivateKey = Deno.env.get("CULQI_PRIVATE_KEY") ?? "";
  if (!culqiPrivateKey) throw new Error("missing_culqi_private_key");

  const attemptId = String(job.payload.payment_attempt_id ?? "");
  const providerObjectId = String(job.payload.provider_object_id ?? "");

  const { data: attempt } = await supabase
    .from("payment_attempts")
    .select("id, order_id, amount_minor, currency, external_reference")
    .eq("id", attemptId)
    .single();
  if (!attempt) return;

  const endpoint = providerObjectId.startsWith("ord_")
    ? `https://api.culqi.com/v2/orders/${encodeURIComponent(providerObjectId)}`
    : `https://api.culqi.com/v2/charges/${encodeURIComponent(providerObjectId)}`;

  const resp = await fetch(endpoint, {
    headers: { authorization: `Bearer ${culqiPrivateKey}` },
  });
  if (!resp.ok) {
    throw new Error(`culqi_api_failed_${resp.status}`);
  }
  const providerData = (await resp.json()) as {
    amount?: number;
    currency_code?: string;
    state?: string;
    outcome?: { type?: string };
    order_number?: string;
    id?: string;
  };

  const normalizedStatus =
    providerData.state === "paid" || providerData.outcome?.type === "venta_exitosa"
      ? "paid"
      : providerData.state === "expired"
        ? "expired"
        : "failed";

  const verdict = evaluatePaymentReconciliation({
    expectedAmountMinor: attempt.amount_minor,
    providerAmountMinor: Number(providerData.amount ?? -1),
    expectedCurrency: attempt.currency,
    providerCurrency: String(providerData.currency_code ?? ""),
    expectedReference: attempt.external_reference,
    providerReference: String(providerData.order_number ?? providerData.id ?? ""),
    providerStatus: normalizedStatus,
  });

  await supabase
    .from("payment_attempts")
    .update({
      state: verdict,
      verified_at: verdict === "verified" ? new Date().toISOString() : null,
      reconciliation_reason:
        verdict === "manual_review"
          ? "Discrepancia detectada en consulta autoritativa contra Culqi."
          : null,
    })
    .eq("id", attempt.id);

  if (verdict === "verified") {
    await supabase.rpc("transition_order_state", {
      p_order_id: attempt.order_id,
      p_next_state: "paid",
      p_reason: "verified_by_culqi_api",
    });
  }
}

async function handlePushFcm(
  supabase: ReturnType<typeof createServiceClient>,
  job: OutboxJobRow,
): Promise<void> {
  const fcmSaJson = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON") ?? "";
  const fcmProjectId = Deno.env.get("FIREBASE_PROJECT_ID") ?? "";
  if (!fcmSaJson || !fcmProjectId) return; // Push opcional hasta configurar Firebase

  const eventType = String(job.payload.event_type ?? "handoff_required") as
    | "handoff_required"
    | "payment_verified"
    | "payment_manual_review";
  const entityCode = String(job.payload.entity_code ?? "");
  const push = buildSanitizedOperatorPush(eventType, entityCode);

  const { data: members } = await supabase
    .from("business_members")
    .select("user_id")
    .eq("business_id", job.business_id)
    .eq("status", "active");
  const userIds = (members ?? []).map((m) => m.user_id);
  if (userIds.length === 0) return;

  const { data: tokens } = await supabase
    .from("device_tokens")
    .select("token_reference")
    .in("user_id", userIds)
    .eq("enabled", true);
  if (!tokens || tokens.length === 0) return;

  const accessToken = await getGoogleAccessToken(
    fcmSaJson,
    "https://www.googleapis.com/auth/firebase.messaging",
  );

  for (const row of tokens) {
    await fetch(
      `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(fcmProjectId)}/messages:send`,
      {
        method: "POST",
        headers: {
          authorization: `Bearer ${accessToken}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({
          message: {
            token: row.token_reference,
            notification: { title: push.title, body: push.body },
            data: { route: push.route },
          },
        }),
      },
    );
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  const expectedInternalKey = Deno.env.get("INTERNAL_WORKER_SECRET") ?? "";
  const providedKey = req.headers.get("x-internal-worker-secret") ?? "";
  if (!expectedInternalKey || !timingSafeEqual(expectedInternalKey, providedKey)) {
    return jsonResponse(401, { error: "unauthorized_worker_invocation" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const { data: jobs, error } = await supabase.rpc("claim_outbox_jobs", {
      p_limit: 10,
      p_lock_seconds: 60,
    });
    if (error) throw error;

    let completed = 0;
    let retried = 0;
    let deadLettered = 0;

    for (const job of (jobs ?? []) as OutboxJobRow[]) {
      try {
        switch (job.type) {
          case "whatsapp_send":
            await handleWhatsAppSend(supabase, job);
            break;
          case "culqi_reconcile":
            await handleCulqiReconcile(supabase, job);
            break;
          case "push_fcm":
            await handlePushFcm(supabase, job);
            break;
          default:
            break;
        }
        await supabase
          .from("outbox_jobs")
          .update({ state: "completed", locked_until: null, last_error: null })
          .eq("id", job.id);
        completed++;
      } catch (jobErr) {
        const isDead = job.attempts >= job.max_attempts;
        const backoffSecs = computeExponentialBackoffSeconds(job.attempts);
        await supabase
          .from("outbox_jobs")
          .update({
            state: isDead ? "dead_letter" : "failed",
            locked_until: null,
            run_after: new Date(Date.now() + backoffSecs * 1000).toISOString(),
            last_error: String(jobErr).slice(0, 500),
          })
          .eq("id", job.id);
        if (isDead) deadLettered++;
        else retried++;
      }
    }

    return jsonResponse(
      200,
      {
        status: "ok",
        claimed_jobs: (jobs ?? []).length,
        completed,
        retried,
        dead_lettered: deadLettered,
      },
      correlationId,
    );
  } catch (err) {
    console.error("outbox_worker_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_outbox_worker_error" }, correlationId);
  }
});
