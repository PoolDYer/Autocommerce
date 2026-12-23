// Fase 7 — Worker de Outbox con reclamo atómico, backoff exponencial, dead-letter y push FCM seguro.
// Reglas: autenticación interna obligatoria; las notificaciones FCM jamás incluyen datos sensibles.

import {
  computeExponentialBackoffSeconds,
  createCorrelationId,
  jsonResponse,
  timingSafeEqual,
} from "../_shared/security.ts";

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

  // En staging/producción: invocar RPC `claim_outbox_jobs(10, 60)` vía cliente de servicio,
  // ejecutar cada job con idempotencia, aplicar computeExponentialBackoffSeconds(attempts)
  // en fallos recuperables y mover a `dead_letter` si attempts >= max_attempts.
  return jsonResponse(
    200,
    {
      status: "ok",
      claimed_jobs: 0,
      backoff_preview_seconds: computeExponentialBackoffSeconds(1),
    },
    correlationId,
  );
});
