// Verificación server-side de suscripciones de Google Play Billing.
// Reglas:
// - Solo Owner autenticado del business_id.
// - Impide reutilización de purchaseToken (hash SHA-256) entre distintos comercios.
// - Consulta Google Play Developer API subscriptionsv2.get y ejecuta acknowledge si corresponde.
// - Actualiza `subscriptions` y registra auditoría en `audit_logs`.

import { createCorrelationId, jsonResponse, sha256Hex } from "../_shared/security.ts";
import {
  createServiceClient,
  getGoogleAccessToken,
  requireTenantMembership,
} from "../_shared/supabase.ts";

interface VerifyBillingRequest {
  business_id?: string;
  product_id?: string;
  base_plan_id?: string;
  purchase_token?: string;
}

const PLAY_SCOPE = "https://www.googleapis.com/auth/androidpublisher";

function mapGooglePlayState(playState: string): string {
  switch (playState) {
    case "SUBSCRIPTION_STATE_ACTIVE":
      return "active";
    case "SUBSCRIPTION_STATE_IN_GRACE_PERIOD":
      return "grace_period";
    case "SUBSCRIPTION_STATE_ON_HOLD":
      return "on_hold";
    case "SUBSCRIPTION_STATE_CANCELED":
      return "canceled_pending_expiry";
    case "SUBSCRIPTION_STATE_PENDING":
      return "pending";
    case "SUBSCRIPTION_STATE_EXPIRED":
      return "expired";
    default:
      return "free";
  }
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let body: VerifyBillingRequest;
  try {
    body = (await req.json()) as VerifyBillingRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!body.business_id || !body.product_id || !body.purchase_token) {
    return jsonResponse(400, { error: "invalid_billing_payload" }, correlationId);
  }

  const expectedPackage = Deno.env.get("GOOGLE_PLAY_PACKAGE_NAME") ?? "";
  const serviceAccountJson = Deno.env.get("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON") ?? "";
  if (!expectedPackage || !serviceAccountJson) {
    return jsonResponse(
      503,
      { error: "play_billing_backend_not_configured" },
      correlationId,
    );
  }

  try {
    const supabase = createServiceClient();
    const auth = await requireTenantMembership(req, supabase, body.business_id, true);
    if (!auth) {
      return jsonResponse(403, { error: "owner_authorization_required" }, correlationId);
    }

    const tokenRef = await sha256Hex(body.purchase_token);

    // Impedir reutilización del mismo purchaseToken en otro negocio
    const { data: existingTokenOwner } = await supabase
      .from("subscriptions")
      .select("business_id")
      .eq("token_reference", tokenRef)
      .maybeSingle();

    if (existingTokenOwner && existingTokenOwner.business_id !== body.business_id) {
      return jsonResponse(409, { error: "purchase_token_already_bound" }, correlationId);
    }

    // Consultar Google Play Developer API subscriptionsv2.get
    const accessToken = await getGoogleAccessToken(serviceAccountJson, PLAY_SCOPE);
    const getUrl =
      `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/` +
      `${encodeURIComponent(expectedPackage)}/purchases/subscriptionsv2/tokens/` +
      `${encodeURIComponent(body.purchase_token)}`;

    const playResp = await fetch(getUrl, {
      headers: { authorization: `Bearer ${accessToken}` },
    });
    if (!playResp.ok) {
      return jsonResponse(
        502,
        { error: "google_play_verification_failed", provider_status: playResp.status },
        correlationId,
      );
    }

    const subData = (await playResp.json()) as {
      subscriptionState?: string;
      acknowledgementState?: string;
      lineItems?: Array<{ productId?: string; expiryTime?: string; offerDetails?: { basePlanId?: string } }>;
    };

    const lineItem = subData.lineItems?.[0];
    const verifiedState = mapGooglePlayState(subData.subscriptionState ?? "");
    const resolvedBasePlan =
      lineItem?.offerDetails?.basePlanId ?? body.base_plan_id ?? "monthly";
    const resolvedProduct = lineItem?.productId ?? body.product_id;
    const expiresAt = lineItem?.expiryTime ?? null;

    // Acknowledge idempotente si Google Play aún no lo registró
    if (
      subData.acknowledgementState === "ACKNOWLEDGEMENT_STATE_PENDING" &&
      (verifiedState === "active" || verifiedState === "grace_period")
    ) {
      const ackUrl =
        `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/` +
        `${encodeURIComponent(expectedPackage)}/purchases/subscriptions/` +
        `${encodeURIComponent(resolvedProduct)}/tokens/` +
        `${encodeURIComponent(body.purchase_token)}:acknowledge`;

      await fetch(ackUrl, {
        method: "POST",
        headers: {
          authorization: `Bearer ${accessToken}`,
          "content-type": "application/json",
        },
        body: JSON.stringify({}),
      });
    }

    await supabase.from("subscriptions").upsert(
      {
        business_id: body.business_id,
        owner_user_id: auth.userId,
        provider: "google_play",
        product_id: resolvedProduct,
        base_plan_id: resolvedBasePlan,
        token_reference: tokenRef,
        state: verifiedState,
        expires_at: expiresAt,
        updated_at: new Date().toISOString(),
      },
      { onConflict: "business_id" },
    );

    await supabase.from("audit_logs").insert({
      business_id: body.business_id,
      actor_id: auth.userId,
      action: "subscription_verified",
      entity_type: "subscription",
      entity_id: body.business_id,
      metadata: { state: verifiedState, base_plan_id: resolvedBasePlan, expires_at: expiresAt },
    });

    return jsonResponse(
      200,
      {
        status: "verified",
        subscription_state: verifiedState,
        base_plan_id: resolvedBasePlan,
        expires_at: expiresAt,
      },
      correlationId,
    );
  } catch (err) {
    console.error("billing_verify_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_billing_verify_error" }, correlationId);
  }
});
