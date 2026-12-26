// Utilidades de cliente Supabase (service_role), autenticación JWT por tenant,
// intercambio OAuth2 con Service Account (Google Play / FCM v1) y validación OIDC Pub/Sub.

import { createClient, type SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

export function createServiceClient(): SupabaseClient {
  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!url || !serviceKey) {
    throw new Error("missing_supabase_service_config");
  }
  return createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export interface AuthenticatedContext {
  userId: string;
  userEmail: string | null;
  role: "owner" | "operator";
  businessId: string;
}

export async function requireAuthenticatedUser(
  req: Request,
  supabase: SupabaseClient,
): Promise<{ userId: string; email: string | null } | null> {
  const authHeader = req.headers.get("authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) {
    return null;
  }
  const jwt = authHeader.slice("Bearer ".length).trim();
  if (!jwt) return null;

  const { data, error } = await supabase.auth.getUser(jwt);
  if (error || !data?.user) {
    return null;
  }
  return { userId: data.user.id, email: data.user.email ?? null };
}

export async function requireTenantMembership(
  req: Request,
  supabase: SupabaseClient,
  businessId: string,
  requireOwner = false,
): Promise<AuthenticatedContext | null> {
  const user = await requireAuthenticatedUser(req, supabase);
  if (!user) return null;

  const { data, error } = await supabase
    .from("business_members")
    .select("role, status")
    .eq("business_id", businessId)
    .eq("user_id", user.userId)
    .eq("status", "active")
    .maybeSingle();

  if (error || !data) return null;
  const role = data.role as "owner" | "operator";
  if (requireOwner && role !== "owner") {
    return null;
  }

  return {
    userId: user.userId,
    userEmail: user.email,
    role,
    businessId,
  };
}

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const b of bytes) binary += String.fromCharCode(b);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function base64UrlDecode(str: string): Uint8Array {
  const padded = str.replace(/-/g, "+").replace(/_/g, "/") +
    "===".slice((str.length + 3) % 4);
  const binary = atob(padded);
  const out = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) out[i] = binary.charCodeAt(i);
  return out;
}

function pemToArrayBuffer(pem: string): ArrayBuffer {
  const clean = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s+/g, "");
  const binary = atob(clean);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes.buffer;
}

/**
 * Obtiene un Access Token OAuth2 mediante Service Account JWT (RS256)
 * para Google Play Developer API o Firebase Cloud Messaging HTTP v1.
 */
export async function getGoogleAccessToken(
  serviceAccountJson: string,
  scope: string,
): Promise<string> {
  const sa = JSON.parse(serviceAccountJson) as {
    client_email: string;
    private_key: string;
    token_uri?: string;
  };
  const now = Math.floor(Date.now() / 1000);
  const tokenUri = sa.token_uri ?? "https://oauth2.googleapis.com/token";
  const header = base64UrlEncode(
    new TextEncoder().encode(JSON.stringify({ alg: "RS256", typ: "JWT" })),
  );
  const claimSet = base64UrlEncode(
    new TextEncoder().encode(
      JSON.stringify({
        iss: sa.client_email,
        scope,
        aud: tokenUri,
        iat: now,
        exp: now + 3600,
      }),
    ),
  );
  const signingInput = `${header}.${claimSet}`;
  const cryptoKey = await crypto.subtle.importKey(
    "pkcs8",
    pemToArrayBuffer(sa.private_key),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sigBuffer = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    cryptoKey,
    new TextEncoder().encode(signingInput),
  );
  const assertion = `${signingInput}.${base64UrlEncode(new Uint8Array(sigBuffer))}`;

  const resp = await fetch(tokenUri, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion,
    }),
  });
  if (!resp.ok) {
    throw new Error(`google_oauth_failed_${resp.status}`);
  }
  const data = (await resp.json()) as { access_token?: string };
  if (!data.access_token) {
    throw new Error("google_oauth_missing_access_token");
  }
  return data.access_token;
}

/**
 * Verifica un JWT OIDC emitido por Google Pub/Sub contra el JWKS oficial de Google,
 * validando firma RS256, expiración, emisor (`iss`) y audiencia (`aud`).
 */
export async function verifyGooglePubSubOidcToken(
  token: string,
  expectedAudience: string,
): Promise<boolean> {
  const parts = token.split(".");
  if (parts.length !== 3) return false;

  const header = JSON.parse(
    new TextDecoder().decode(base64UrlDecode(parts[0])),
  ) as { alg?: string; kid?: string };
  const payload = JSON.parse(
    new TextDecoder().decode(base64UrlDecode(parts[1])),
  ) as { iss?: string; aud?: string; exp?: number; email_verified?: boolean };

  if (header.alg !== "RS256" || !header.kid) return false;
  const now = Math.floor(Date.now() / 1000);
  if (!payload.exp || payload.exp <= now) return false;
  if (
    payload.iss !== "https://accounts.google.com" &&
    payload.iss !== "accounts.google.com"
  ) {
    return false;
  }
  if (expectedAudience && payload.aud !== expectedAudience) return false;

  const jwksResp = await fetch("https://www.googleapis.com/oauth2/v3/certs");
  if (!jwksResp.ok) return false;
  const jwks = (await jwksResp.json()) as { keys?: Array<JsonWebKey & { kid?: string }> };
  const jwk = jwks.keys?.find((k) => k.kid === header.kid);
  if (!jwk) return false;

  const key = await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const sigBytes = base64UrlDecode(parts[2]);
  const signingData = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
  return await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, sigBytes, signingData);
}

export async function recordWebhookIdempotency(
  supabase: SupabaseClient,
  params: {
    provider: "whatsapp" | "culqi" | "google_play_rtdn";
    eventKey: string;
    payloadHash: string;
    connectionId?: string | null;
  },
): Promise<{ isDuplicate: boolean }> {
  const { error } = await supabase.from("webhook_events").insert({
    provider: params.provider,
    connection_id: params.connectionId ?? null,
    event_key: params.eventKey,
    payload_hash: params.payloadHash,
    state: "received",
  });
  if (error) {
    if (error.code === "23505") {
      return { isDuplicate: true };
    }
    throw error;
  }
  return { isDuplicate: false };
}

export async function enqueueOutboxJob(
  supabase: SupabaseClient,
  params: {
    businessId: string;
    type: string;
    idempotencyKey: string;
    payload: Record<string, unknown>;
  },
): Promise<void> {
  const { error } = await supabase.from("outbox_jobs").upsert(
    {
      business_id: params.businessId,
      type: params.type,
      idempotency_key: params.idempotencyKey,
      payload: params.payload,
      state: "pending",
    },
    { onConflict: "idempotency_key", ignoreDuplicates: true },
  );
  if (error) throw error;
}
