// Consulta y reconciliación autoritativa en demanda contra Culqi API.

import {
  createCorrelationId,
  evaluatePaymentReconciliation,
  jsonResponse,
} from "../_shared/security.ts";
import { createServiceClient, requireTenantMembership } from "../_shared/supabase.ts";

interface PaymentStatusRequest {
  business_id?: string;
  order_id?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let body: PaymentStatusRequest;
  try {
    body = (await req.json()) as PaymentStatusRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!body.business_id || !body.order_id) {
    return jsonResponse(400, { error: "invalid_payment_status_request" }, correlationId);
  }

  const culqiPrivateKey = Deno.env.get("CULQI_PRIVATE_KEY") ?? "";
  if (!culqiPrivateKey) {
    return jsonResponse(503, { error: "culqi_not_configured" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const auth = await requireTenantMembership(req, supabase, body.business_id, false);
    if (!auth) {
      return jsonResponse(403, { error: "forbidden_tenant" }, correlationId);
    }

    const { data: attempt } = await supabase
      .from("payment_attempts")
      .select("id, order_id, external_reference, amount_minor, currency, state")
      .eq("business_id", body.business_id)
      .eq("order_id", body.order_id)
      .order("created_at", { ascending: false })
      .limit(1)
      .maybeSingle();

    if (!attempt) {
      return jsonResponse(404, { error: "payment_attempt_not_found" }, correlationId);
    }

    if (attempt.state === "verified" || attempt.state === "reconciled_manually") {
      return jsonResponse(200, { status: attempt.state, reference: attempt.external_reference }, correlationId);
    }

    const endpoint = attempt.external_reference.startsWith("ord_")
      ? `https://api.culqi.com/v2/orders/${encodeURIComponent(attempt.external_reference)}`
      : `https://api.culqi.com/v2/charges/${encodeURIComponent(attempt.external_reference)}`;

    const culqiResp = await fetch(endpoint, {
      headers: { authorization: `Bearer ${culqiPrivateKey}` },
    });
    if (!culqiResp.ok) {
      return jsonResponse(502, { error: "culqi_query_failed", provider_status: culqiResp.status }, correlationId);
    }

    const providerData = (await culqiResp.json()) as {
      amount?: number;
      currency_code?: string;
      state?: string;
      outcome?: { type?: string };
      id?: string;
      order_number?: string;
    };

    const normalizedStatus =
      providerData.state === "paid" || providerData.outcome?.type === "venta_exitosa"
        ? "paid"
        : providerData.state === "expired"
          ? "expired"
          : providerData.state === "pending"
            ? "pending"
            : "failed";

    if (normalizedStatus === "pending") {
      return jsonResponse(200, { status: "pending", reference: attempt.external_reference }, correlationId);
    }

    const verdict = evaluatePaymentReconciliation({
      expectedAmountMinor: attempt.amount_minor,
      providerAmountMinor: Number(providerData.amount ?? -1),
      expectedCurrency: attempt.currency,
      providerCurrency: String(providerData.currency_code ?? ""),
      expectedReference: attempt.external_reference,
      providerReference: String(providerData.id ?? providerData.order_number ?? ""),
      providerStatus: normalizedStatus,
    });

    await supabase
      .from("payment_attempts")
      .update({
        state: verdict,
        verified_at: verdict === "verified" ? new Date().toISOString() : null,
      })
      .eq("id", attempt.id);

    if (verdict === "verified") {
      await supabase.rpc("transition_order_state", {
        p_order_id: attempt.order_id,
        p_next_state: "paid",
        p_reason: "verified_on_demand_culqi",
      });
    }

    return jsonResponse(200, { status: verdict, reference: attempt.external_reference }, correlationId);
  } catch (err) {
    console.error("payment_status_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_payment_status_error" }, correlationId);
  }
});
