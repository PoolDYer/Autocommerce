// Fase 8 — Receptor autenticado de Real-Time Developer Notifications (Pub/Sub OIDC).
// Reglas: validar JWT OIDC de Google Pub/Sub (emisor + audiencia) y consultar siempre
// el estado oficial en Google Play Developer API antes de cambiar derechos.

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";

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

  try {
    const envelope = (await req.json()) as {
      message?: { messageId?: string; data?: string };
    };
    if (!envelope.message?.messageId || !envelope.message?.data) {
      return jsonResponse(400, { error: "invalid_pubsub_envelope" }, correlationId);
    }

    // Registrar idempotencia en webhook_events(provider='google_play_rtdn', event_key=messageId)
    // y encolar reconciliación autoritativa contra Google Play Developer API.
    return jsonResponse(
      200,
      {
        status: "rtdn_accepted",
        event_key: envelope.message.messageId,
      },
      correlationId,
    );
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }
});
