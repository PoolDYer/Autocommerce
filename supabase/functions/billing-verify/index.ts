// Fase 8 — Verificación server-side de suscripciones de Google Play Billing.
// Reglas: solo Owner autenticado, consultar Google Play Developer API,
// impedir reutilización de purchaseToken en otro negocio, acknowledge idempotente.

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";

interface VerifyBillingRequest {
  business_id?: string;
  product_id?: string;
  purchase_token?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  const authHeader = req.headers.get("authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return jsonResponse(401, { error: "missing_bearer_token" }, correlationId);
  }

  try {
    const body = (await req.json()) as VerifyBillingRequest;
    if (!body.business_id || !body.product_id || !body.purchase_token) {
      return jsonResponse(400, { error: "invalid_billing_payload" }, correlationId);
    }

    const expectedPackage = Deno.env.get("GOOGLE_PLAY_PACKAGE_NAME") ?? "";
    if (!expectedPackage) {
      return jsonResponse(
        503,
        { error: "play_billing_backend_not_configured" },
        correlationId,
      );
    }

    // Nunca activar Pro solo por el reporte del dispositivo:
    // 1. Verificar JWT y membresía role='owner' sobre body.business_id.
    // 2. Comprobar que token_reference (hash del purchase_token) no pertenezca a otro business_id.
    // 3. Consultar Android Publisher API subscriptionsv2.get(expectedPackage, purchase_token).
    // 4. Acknowledge si corresponde y actualizar `subscriptions` dentro de transacción idempotente.
    return jsonResponse(
      202,
      {
        status: "verification_contract_ready",
        package_name: expectedPackage,
        business_id: body.business_id,
      },
      correlationId,
    );
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }
});
