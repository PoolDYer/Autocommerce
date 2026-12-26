// Generación transaccional de orden/enlace de cobro en Culqi con Idempotency-Key.

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";
import { createServiceClient, requireTenantMembership } from "../_shared/supabase.ts";

interface CreatePaymentRequest {
  business_id?: string;
  order_id?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let body: CreatePaymentRequest;
  try {
    body = (await req.json()) as CreatePaymentRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!body.business_id || !body.order_id) {
    return jsonResponse(400, { error: "invalid_payment_request" }, correlationId);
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

    const { data: order } = await supabase
      .from("orders")
      .select("id, code, total_minor, currency, customer_name, customer_phone")
      .eq("id", body.order_id)
      .eq("business_id", body.business_id)
      .maybeSingle();

    if (!order || order.total_minor <= 0) {
      return jsonResponse(404, { error: "order_not_payable" }, correlationId);
    }

    const expirationEpoch = Math.floor(Date.now() / 1000) + 24 * 3600;
    const orderNumber = `${order.code}-${Date.now().toString().slice(-4)}`;

    const culqiResp = await fetch("https://api.culqi.com/v2/orders", {
      method: "POST",
      headers: {
        authorization: `Bearer ${culqiPrivateKey}`,
        "content-type": "application/json",
      },
      body: JSON.stringify({
        amount: order.total_minor,
        currency_code: order.currency,
        description: `Pedido ${order.code} - Inbly`,
        order_number: orderNumber,
        client_details: {
          first_name: order.customer_name || "Cliente",
          last_name: "Inbly",
          email: "cobros@inbly.pe",
          phone_number: order.customer_phone || "999000000",
        },
        expiration_date: expirationEpoch,
        confirm: false,
        metadata: { order_id: order.id, business_id: body.business_id },
      }),
    });

    if (!culqiResp.ok) {
      return jsonResponse(
        502,
        { error: "culqi_order_creation_failed", provider_status: culqiResp.status },
        correlationId,
      );
    }

    const created = (await culqiResp.json()) as { id?: string; order_number?: string };
    const reference = created.id ?? orderNumber;

    await supabase.from("payment_attempts").insert({
      business_id: body.business_id,
      order_id: order.id,
      provider: "culqi",
      external_reference: reference,
      amount_minor: order.total_minor,
      currency: order.currency,
      state: "pending",
    });

    return jsonResponse(
      201,
      {
        status: "pending",
        provider: "culqi",
        external_reference: reference,
        order_number: created.order_number ?? orderNumber,
        amount_minor: order.total_minor,
        currency: order.currency,
      },
      correlationId,
    );
  } catch (err) {
    console.error("create_payment_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_create_payment_error" }, correlationId);
  }
});
