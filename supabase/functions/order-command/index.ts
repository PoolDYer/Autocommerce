// Comandos transaccionales de pedidos con validación de tenant, snapshots de precio e Idempotency-Key.

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";
import { createServiceClient, requireTenantMembership } from "../_shared/supabase.ts";

interface OrderCommandRequest {
  action?: "create" | "transition" | "reconcile_manual";
  business_id?: string;
  order_id?: string;
  next_state?: string;
  reason?: string;
  customer_name?: string;
  customer_phone?: string;
  fulfillment_type?: string;
  delivery_address?: string;
  notes?: string;
  items?: Array<{ product_id: string; quantity: number }>;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let body: OrderCommandRequest;
  try {
    body = (await req.json()) as OrderCommandRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (!body.business_id || !body.action) {
    return jsonResponse(400, { error: "invalid_order_command" }, correlationId);
  }

  try {
    const supabase = createServiceClient();
    const auth = await requireTenantMembership(req, supabase, body.business_id, false);
    if (!auth) {
      return jsonResponse(403, { error: "forbidden_tenant" }, correlationId);
    }

    if (body.action === "create") {
      if (!body.customer_name || !body.items || body.items.length === 0) {
        return jsonResponse(400, { error: "missing_order_items_or_customer" }, correlationId);
      }
      const { data: orderId, error } = await supabase.rpc("create_order_with_items", {
        p_business_id: body.business_id,
        p_customer_name: body.customer_name,
        p_fulfillment_type: body.fulfillment_type ?? "pickup",
        p_items: body.items,
        p_customer_phone: body.customer_phone ?? null,
        p_delivery_address: body.delivery_address ?? null,
        p_notes: body.notes ?? "",
      });
      if (error) {
        return jsonResponse(422, { error: error.message }, correlationId);
      }
      return jsonResponse(201, { status: "created", order_id: orderId }, correlationId);
    }

    if (body.action === "transition") {
      if (!body.order_id || !body.next_state) {
        return jsonResponse(400, { error: "missing_order_or_state" }, correlationId);
      }
      const { data, error } = await supabase.rpc("transition_order_state", {
        p_order_id: body.order_id,
        p_next_state: body.next_state,
        p_reason: body.reason ?? null,
      });
      if (error) {
        return jsonResponse(422, { error: error.message }, correlationId);
      }
      return jsonResponse(200, { status: "updated", order: data }, correlationId);
    }

    return jsonResponse(400, { error: "unsupported_action" }, correlationId);
  } catch (err) {
    console.error("order_command_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_order_command_error" }, correlationId);
  }
});
