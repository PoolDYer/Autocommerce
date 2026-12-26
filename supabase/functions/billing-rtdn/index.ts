// Receptor autenticado de Real-Time Developer Notifications (Google Play Pub/Sub OIDC).
// Reglas:
// - Validar JWT OIDC contra JWKS de Google (emisor, audiencia, firma RS256).
// - Registrar idempotencia en webhook_events(provider='google_play_rtdn', event_key=messageId).
// - Encolar reconciliación autoritativa contra Google Play Developer API.

import { createCorrelationId, jsonResponse, sha256Hex } from "../_shared/security.ts";
import {
  createServiceClient,
  enqueueOutboxJob,
  recordWebhookIdempotency,
  verifyGooglePubSubOidcToken,
} from "../_shared/supabase.ts";

export type SubscriptionLifecycleState =
  | "free"
  | "pending"
  | "active"
  | "grace_period"
  | "on_hold"
  | "canceled_pending_expiry"
  | "revoked"
  | "expired";

export function mapPlayNotificationTypeToState(
  notificationType: number,
): SubscriptionLifecycleState | null {
  switch (notificationType) {
    case 1: // RECOVERED
    case 2: // RENEWED
    case 4: // PURCHASED
    case 7: // RESTARTED
      return "active";
    case 3: // CANCELED (mantiene acceso hasta expires_at)
      return "canceled_pending_expiry";
    case 5: // ON_HOLD
      return "on_hold";
    case 6: // IN_GRACE_PERIOD
      return "grace_period";
    case 12: // REVOKED
      return "revoked";
    case 13: // EXPIRED
      return "expired";
    default:
      return null;
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  const authHeader = req.headers.get("authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return jsonResponse(401, { error: "missing_pubsub_oidc_token" }, correlationId);
  }

  const expectedAudience = Deno.env.get("PUBSUB_RTDN_AUDIENCE") ?? "";
  if (!expectedAudience) {
    return jsonResponse(503, { error: "rtdn_audience_not_configured" }, correlationId);
  }

  const token = authHeader.slice("Bearer ".length).trim();
  const isOidcValid = await verifyGooglePubSubOidcToken(token, expectedAudience);
  if (!isOidcValid) {
    return jsonResponse(401, { error: "invalid_pubsub_oidc_token" }, correlationId);
  }

  const rawBody = await req.text();
  let envelope: { message?: { messageId?: string; data?: string } };
  try {
    envelope = JSON.parse(rawBody);
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!envelope.message?.messageId || !envelope.message?.data) {
    return jsonResponse(400, { error: "invalid_pubsub_envelope" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const payloadHash = await sha256Hex(rawBody);
    const { isDuplicate } = await recordWebhookIdempotency(supabase, {
      provider: "google_play_rtdn",
      eventKey: envelope.message.messageId,
      payloadHash,
    });
    if (isDuplicate) {
      return jsonResponse(200, { status: "duplicate_ignored" }, correlationId);
    }

    const decoded = JSON.parse(atob(envelope.message.data)) as {
      packageName?: string;
      subscriptionNotification?: {
        notificationType?: number;
        purchaseToken?: string;
        subscriptionId?: string;
      };
    };

    const subNotif = decoded.subscriptionNotification;
    if (!subNotif?.purchaseToken || subNotif.notificationType == null) {
      await supabase
        .from("webhook_events")
        .update({ state: "ignored" })
        .eq("provider", "google_play_rtdn")
        .eq("event_key", envelope.message.messageId);
      return jsonResponse(200, { status: "ignored_non_subscription_rtdn" }, correlationId);
    }

    const tokenRef = await sha256Hex(subNotif.purchaseToken);
    const { data: sub } = await supabase
      .from("subscriptions")
      .select("business_id")
      .eq("token_reference", tokenRef)
      .maybeSingle();

    if (sub) {
      const mappedState = mapPlayNotificationTypeToState(subNotif.notificationType);
      await enqueueOutboxJob(supabase, {
        businessId: sub.business_id,
        type: "play_rtdn_reconcile",
        idempotencyKey: `rtdn-${envelope.message.messageId}`,
        payload: {
          business_id: sub.business_id,
          purchase_token: subNotif.purchaseToken,
          notification_type: subNotif.notificationType,
          hint_state: mappedState,
        },
      });
    }

    await supabase
      .from("webhook_events")
      .update({ state: "processed" })
      .eq("provider", "google_play_rtdn")
      .eq("event_key", envelope.message.messageId);

    return jsonResponse(
      200,
      {
        status: "rtdn_processed",
        event_key: envelope.message.messageId,
      },
      correlationId,
    );
  } catch (err) {
    console.error("billing_rtdn_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_rtdn_error" }, correlationId);
  }
});
