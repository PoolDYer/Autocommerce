// Eliminación autenticada de cuenta y datos (requisito obligatorio Google Play + Ley 29733 Perú).
// Reglas:
// - Requiere JWT válido y confirmación explícita ("ELIMINAR").
// - Registra solicitud en account_deletion_requests para trazabilidad legal.
// - Revoca device_tokens, desvincula membresías, marca negocios sin otros owners como 'deleted'
//   y elimina la cuenta de auth.users vía Admin API.

import { createCorrelationId, jsonResponse } from "../_shared/security.ts";
import { createServiceClient, requireAuthenticatedUser } from "../_shared/supabase.ts";

interface AccountDeletionRequest {
  confirmation?: string;
  reason?: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const correlationId = createCorrelationId(req);
  if (req.method !== "POST") {
    return jsonResponse(405, { error: "method_not_allowed" }, correlationId);
  }

  let body: AccountDeletionRequest;
  try {
    body = (await req.json()) as AccountDeletionRequest;
  } catch {
    return jsonResponse(400, { error: "malformed_payload" }, correlationId);
  }

  if (body.confirmation?.trim().toUpperCase() !== "ELIMINAR") {
    return jsonResponse(
      400,
      { error: "explicit_confirmation_required" },
      correlationId,
    );
  }

  try {
    const supabase = createServiceClient();
    const user = await requireAuthenticatedUser(req, supabase);
    if (!user) {
      return jsonResponse(401, { error: "unauthenticated" }, correlationId);
    }

    const { data: reqRow } = await supabase
      .from("account_deletion_requests")
      .insert({
        user_id: user.userId,
        user_email: user.email,
        reason: (body.reason ?? "").trim().slice(0, 500),
        status: "processing",
      })
      .select("id")
      .single();

    // 1. Revocar tokens de notificación push
    await supabase.from("device_tokens").delete().eq("user_id", user.userId);

    // 2. Identificar negocios donde el usuario es el único propietario activo
    const { data: memberships } = await supabase
      .from("business_members")
      .select("business_id, role")
      .eq("user_id", user.userId);

    for (const m of memberships ?? []) {
      if (m.role === "owner") {
        const { count } = await supabase
          .from("business_members")
          .select("user_id", { count: "exact", head: true })
          .eq("business_id", m.business_id)
          .eq("role", "owner")
          .eq("status", "active")
          .neq("user_id", user.userId);

        if ((count ?? 0) === 0) {
          await supabase
            .from("businesses")
            .update({ status: "deleted" })
            .eq("id", m.business_id);
        }
      }
    }

    // 3. Eliminar membresías y perfil
    await supabase.from("business_members").delete().eq("user_id", user.userId);
    await supabase.from("profiles").delete().eq("id", user.userId);

    // 4. Eliminar usuario en Supabase Auth
    const { error: deleteErr } = await supabase.auth.admin.deleteUser(user.userId);
    if (deleteErr) {
      if (reqRow?.id) {
        await supabase
          .from("account_deletion_requests")
          .update({ status: "failed" })
          .eq("id", reqRow.id);
      }
      throw deleteErr;
    }

    if (reqRow?.id) {
      await supabase
        .from("account_deletion_requests")
        .update({ status: "completed", completed_at: new Date().toISOString() })
        .eq("id", reqRow.id);
    }

    return jsonResponse(200, { status: "account_deleted" }, correlationId);
  } catch (err) {
    console.error("account_deletion_error", correlationId, String(err));
    return jsonResponse(500, { error: "internal_account_deletion_error" }, correlationId);
  }
});
