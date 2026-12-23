-- ============================================================================
-- AutoCommerce — Migración Inicial Fase 2 (22 tablas, FK compuestas, RLS y RPCs)
-- Basada en PLAN_MAESTRO_ANTIGRAVITY.md (Sección 7) y docs/DATABASE.md
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. Identidad y multiempresa
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name text NOT NULL CHECK (char_length(trim(display_name)) > 0),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.businesses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  business_type text NOT NULL DEFAULT 'restaurant',
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'deleted')),
  timezone text NOT NULL DEFAULT 'America/Lima',
  currency text NOT NULL DEFAULT 'PEN' CHECK (char_length(currency) = 3),
  settings jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.business_members (
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('owner', 'operator')),
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'invited', 'suspended')),
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (business_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_business_members_user ON public.business_members (user_id, status);

CREATE TABLE IF NOT EXISTS public.business_hours (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  weekday smallint NOT NULL CHECK (weekday BETWEEN 0 AND 6),
  open_at time NOT NULL,
  close_at time NOT NULL,
  is_closed boolean NOT NULL DEFAULT false,
  UNIQUE (business_id, weekday)
);

CREATE TABLE IF NOT EXISTS public.business_faqs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  question text NOT NULL CHECK (char_length(trim(question)) > 0),
  answer text NOT NULL CHECK (char_length(trim(answer)) > 0),
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_business_faqs_biz ON public.business_faqs (business_id, active);

-- ----------------------------------------------------------------------------
-- 2. Catálogo (precios en céntimos enteros, FK compuestas por business_id)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  position integer NOT NULL DEFAULT 0 CHECK (position >= 0),
  UNIQUE (business_id, id)
);

CREATE TABLE IF NOT EXISTS public.products (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  category_id uuid NOT NULL,
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  description text NOT NULL DEFAULT '',
  price_minor integer NOT NULL CHECK (price_minor >= 0),
  active boolean NOT NULL DEFAULT true,
  available boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  CONSTRAINT fk_products_category_same_tenant
    FOREIGN KEY (business_id, category_id) REFERENCES public.categories (business_id, id) ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_products_biz_avail ON public.products (business_id, active, available);

CREATE TABLE IF NOT EXISTS public.product_variants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  product_id uuid NOT NULL,
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  price_minor integer NOT NULL CHECK (price_minor >= 0),
  availability boolean NOT NULL DEFAULT true,
  CONSTRAINT fk_variants_product_same_tenant
    FOREIGN KEY (business_id, product_id) REFERENCES public.products (business_id, id) ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- 3. Clientes, canales y conversaciones
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.customers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  channel text NOT NULL CHECK (channel IN ('whatsapp', 'demo')),
  external_contact_id text NOT NULL,
  contact_data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, channel, external_contact_id),
  UNIQUE (business_id, id)
);

CREATE TABLE IF NOT EXISTS public.channel_connections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  provider text NOT NULL CHECK (provider IN ('whatsapp_cloud', 'demo')),
  external_account_id text NOT NULL,
  status text NOT NULL DEFAULT 'disconnected' CHECK (status IN ('connected', 'disconnected', 'error')),
  secret_reference text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, external_account_id),
  UNIQUE (business_id, id)
);

CREATE TABLE IF NOT EXISTS public.conversations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL,
  connection_id uuid NOT NULL,
  state text NOT NULL DEFAULT 'bot_active' CHECK (state IN ('bot_active', 'human_handoff', 'closed')),
  last_inbound_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  CONSTRAINT fk_conversations_customer_same_tenant
    FOREIGN KEY (business_id, customer_id) REFERENCES public.customers (business_id, id) ON DELETE CASCADE,
  CONSTRAINT fk_conversations_connection_same_tenant
    FOREIGN KEY (business_id, connection_id) REFERENCES public.channel_connections (business_id, id) ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_conversations_biz_state ON public.conversations (business_id, state, last_inbound_at DESC);

CREATE TABLE IF NOT EXISTS public.messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  conversation_id uuid NOT NULL,
  external_message_id text,
  direction text NOT NULL CHECK (direction IN ('inbound', 'outbound')),
  sender_type text NOT NULL CHECK (sender_type IN ('customer', 'bot', 'operator')),
  body text NOT NULL,
  status text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'delivered', 'read', 'failed')),
  sent_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, external_message_id),
  CONSTRAINT fk_messages_conversation_same_tenant
    FOREIGN KEY (business_id, conversation_id) REFERENCES public.conversations (business_id, id) ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- 4. Pedidos y cobros (totales enteros + snapshots + estados independientes)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL,
  state text NOT NULL DEFAULT 'draft'
    CHECK (state IN ('draft', 'confirmed', 'awaiting_payment', 'paid', 'preparing', 'ready', 'fulfilled', 'canceled')),
  total_minor integer NOT NULL DEFAULT 0 CHECK (total_minor >= 0),
  currency text NOT NULL DEFAULT 'PEN' CHECK (char_length(currency) = 3),
  fulfillment_type text NOT NULL DEFAULT 'pickup',
  notes text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, id),
  CONSTRAINT fk_orders_customer_same_tenant
    FOREIGN KEY (business_id, customer_id) REFERENCES public.customers (business_id, id) ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS idx_orders_biz_state ON public.orders (business_id, state, created_at DESC);

CREATE TABLE IF NOT EXISTS public.order_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  order_id uuid NOT NULL,
  product_id uuid NOT NULL,
  quantity integer NOT NULL CHECK (quantity > 0),
  unit_price_minor integer NOT NULL CHECK (unit_price_minor >= 0),
  name_snapshot text NOT NULL CHECK (char_length(trim(name_snapshot)) > 0),
  CONSTRAINT fk_order_items_order_same_tenant
    FOREIGN KEY (business_id, order_id) REFERENCES public.orders (business_id, id) ON DELETE CASCADE,
  CONSTRAINT fk_order_items_product_same_tenant
    FOREIGN KEY (business_id, product_id) REFERENCES public.products (business_id, id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS public.payment_attempts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  order_id uuid NOT NULL,
  provider text NOT NULL CHECK (provider IN ('fake', 'culqi_sandbox', 'manual')),
  reference text NOT NULL,
  amount_minor integer NOT NULL CHECK (amount_minor >= 0),
  currency text NOT NULL DEFAULT 'PEN',
  state text NOT NULL DEFAULT 'pending'
    CHECK (state IN ('pending', 'verified', 'expired', 'failed', 'refunded', 'manual_review', 'reconciled_manually')),
  verified_at timestamptz,
  reconciled_by uuid REFERENCES auth.users(id),
  reconciliation_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (business_id, provider, reference),
  CONSTRAINT fk_payments_order_same_tenant
    FOREIGN KEY (business_id, order_id) REFERENCES public.orders (business_id, id) ON DELETE CASCADE
);

-- ----------------------------------------------------------------------------
-- 5. Webhooks, Outbox, Planes, Suscripciones, Cuotas, Push y Auditoría
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.webhook_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  provider text NOT NULL CHECK (provider IN ('whatsapp', 'culqi', 'google_play_rtdn')),
  connection_id uuid REFERENCES public.channel_connections(id) ON DELETE SET NULL,
  event_key text NOT NULL,
  payload_hash text NOT NULL,
  state text NOT NULL DEFAULT 'received' CHECK (state IN ('received', 'processed', 'ignored', 'failed')),
  occurred_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (provider, event_key)
);

CREATE TABLE IF NOT EXISTS public.outbox_jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  type text NOT NULL,
  idempotency_key text NOT NULL UNIQUE,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  attempts integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  max_attempts integer NOT NULL DEFAULT 5 CHECK (max_attempts > 0),
  run_after timestamptz NOT NULL DEFAULT now(),
  locked_until timestamptz,
  state text NOT NULL DEFAULT 'pending' CHECK (state IN ('pending', 'processing', 'completed', 'failed', 'dead_letter')),
  last_error text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_outbox_jobs_claim ON public.outbox_jobs (state, run_after, locked_until);

CREATE TABLE IF NOT EXISTS public.plans (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code text NOT NULL UNIQUE CHECK (code IN ('free', 'pro_monthly', 'pro_annual')),
  active boolean NOT NULL DEFAULT true,
  limits jsonb NOT NULL
);

CREATE TABLE IF NOT EXISTS public.subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL UNIQUE REFERENCES public.businesses(id) ON DELETE CASCADE,
  owner_user_id uuid NOT NULL REFERENCES auth.users(id),
  provider text NOT NULL DEFAULT 'google_play' CHECK (provider IN ('google_play', 'fake')),
  product_id text NOT NULL,
  base_plan_id text NOT NULL,
  token_reference text NOT NULL UNIQUE,
  state text NOT NULL DEFAULT 'free'
    CHECK (state IN ('free', 'pending', 'active', 'grace_period', 'on_hold', 'canceled_pending_expiry', 'revoked', 'expired')),
  current_period_start timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.usage_counters (
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  metric text NOT NULL CHECK (metric IN ('auto_replies', 'orders', 'ai_calls')),
  period_key text NOT NULL,
  used integer NOT NULL DEFAULT 0 CHECK (used >= 0),
  PRIMARY KEY (business_id, metric, period_key)
);

CREATE TABLE IF NOT EXISTS public.device_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  token_reference text NOT NULL,
  installation_id text NOT NULL,
  enabled boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, installation_id)
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  business_id uuid NOT NULL REFERENCES public.businesses(id) ON DELETE CASCADE,
  actor_id uuid REFERENCES auth.users(id),
  action text NOT NULL,
  entity_type text NOT NULL,
  entity_id text NOT NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_audit_logs_biz_time ON public.audit_logs (business_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 6. Funciones auxiliares de autorización multiempresa y RPCs atómicas
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_active_member(p_business_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.business_members bm
    WHERE bm.business_id = p_business_id
      AND bm.user_id = auth.uid()
      AND bm.status = 'active'
  );
$$;

CREATE OR REPLACE FUNCTION public.is_business_owner(p_business_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.business_members bm
    WHERE bm.business_id = p_business_id
      AND bm.user_id = auth.uid()
      AND bm.role = 'owner'
      AND bm.status = 'active'
  );
$$;

-- Incremento atómico de cuota server-side (Sección 5.1 / 7.2)
CREATE OR REPLACE FUNCTION public.increment_usage_counter(
  p_business_id uuid,
  p_metric text,
  p_period_key text,
  p_limit integer
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_used integer;
BEGIN
  INSERT INTO public.usage_counters (business_id, metric, period_key, used)
  VALUES (p_business_id, p_metric, p_period_key, 1)
  ON CONFLICT (business_id, metric, period_key)
  DO UPDATE SET used = public.usage_counters.used + 1
  WHERE public.usage_counters.used < p_limit
  RETURNING used INTO v_used;

  IF v_used IS NULL THEN
    RAISE EXCEPTION 'plan_limit_reached' USING ERRCODE = 'P0001';
  END IF;

  RETURN v_used;
END;
$$;

-- Reclamo atómico de trabajos Outbox con FOR UPDATE SKIP LOCKED (Fase 7)
CREATE OR REPLACE FUNCTION public.claim_outbox_jobs(p_limit integer DEFAULT 10, p_lock_seconds integer DEFAULT 60)
RETURNS SETOF public.outbox_jobs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  WITH candidate AS (
    SELECT id
    FROM public.outbox_jobs
    WHERE state IN ('pending', 'failed')
      AND run_after <= now()
      AND (locked_until IS NULL OR locked_until < now())
      AND attempts < max_attempts
    ORDER BY run_after ASC
    LIMIT p_limit
    FOR UPDATE SKIP LOCKED
  )
  UPDATE public.outbox_jobs j
  SET state = 'processing',
      attempts = j.attempts + 1,
      locked_until = now() + make_interval(secs => p_lock_seconds)
  FROM candidate
  WHERE j.id = candidate.id
  RETURNING j.*;
END;
$$;

-- ----------------------------------------------------------------------------
-- 7. Row Level Security (RLS) — Denegar por defecto en las 22 tablas
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.businesses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_hours ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.business_faqs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.product_variants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.channel_connections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhook_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.outbox_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usage_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- Profiles: solo propio usuario
CREATE POLICY profiles_self_select ON public.profiles FOR SELECT USING (id = auth.uid());
CREATE POLICY profiles_self_write ON public.profiles FOR ALL USING (id = auth.uid()) WITH CHECK (id = auth.uid());

-- Businesses: lectura miembros activos, escritura solo owner
CREATE POLICY businesses_member_select ON public.businesses FOR SELECT USING (public.is_active_member(id));
CREATE POLICY businesses_owner_update ON public.businesses FOR UPDATE USING (public.is_business_owner(id)) WITH CHECK (public.is_business_owner(id));

-- Business members: lectura propia o owner; gestión exclusiva owner
CREATE POLICY members_select ON public.business_members FOR SELECT
  USING (user_id = auth.uid() OR public.is_business_owner(business_id));
CREATE POLICY members_owner_manage ON public.business_members FOR ALL
  USING (public.is_business_owner(business_id))
  WITH CHECK (public.is_business_owner(business_id));

-- Business hours & FAQs: lectura miembros, escritura owner
CREATE POLICY hours_member_select ON public.business_hours FOR SELECT USING (public.is_active_member(business_id));
CREATE POLICY hours_owner_write ON public.business_hours FOR ALL
  USING (public.is_business_owner(business_id)) WITH CHECK (public.is_business_owner(business_id));

CREATE POLICY faqs_member_select ON public.business_faqs FOR SELECT USING (public.is_active_member(business_id));
CREATE POLICY faqs_owner_write ON public.business_faqs FOR ALL
  USING (public.is_business_owner(business_id)) WITH CHECK (public.is_business_owner(business_id));

-- Catálogo: lectura y gestión miembros activos de su negocio
CREATE POLICY categories_tenant_all ON public.categories FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY products_tenant_all ON public.products FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY variants_tenant_all ON public.product_variants FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));

-- Clientes, conversaciones y mensajes: miembros activos de su negocio
CREATE POLICY customers_tenant_all ON public.customers FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY conversations_tenant_all ON public.conversations FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY messages_tenant_all ON public.messages FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));

-- Conexiones de canal: exclusivamente OWNER (operador bloqueado de secretos/integraciones)
CREATE POLICY connections_owner_only ON public.channel_connections FOR ALL
  USING (public.is_business_owner(business_id)) WITH CHECK (public.is_business_owner(business_id));

-- Pedidos y cobros: miembros activos (verificación autoritativa via backend)
CREATE POLICY orders_tenant_all ON public.orders FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY order_items_tenant_all ON public.order_items FOR ALL
  USING (public.is_active_member(business_id)) WITH CHECK (public.is_active_member(business_id));
CREATE POLICY payments_tenant_select ON public.payment_attempts FOR SELECT
  USING (public.is_active_member(business_id));

-- Plans: catálogo público de lectura para autenticados
CREATE POLICY plans_authenticated_select ON public.plans FOR SELECT TO authenticated USING (active = true);

-- Subscriptions: exclusivamente OWNER (operador no puede leer ni tocar billing)
CREATE POLICY subscriptions_owner_select ON public.subscriptions FOR SELECT
  USING (public.is_business_owner(business_id));

-- Usage counters: lectura miembros; escritura únicamente mediante RPC/backend
CREATE POLICY usage_member_select ON public.usage_counters FOR SELECT
  USING (public.is_active_member(business_id));

-- Device tokens: solo propio usuario
CREATE POLICY device_tokens_self_all ON public.device_tokens FOR ALL
  USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- Audit logs: lectura owner del negocio; escritura backend
CREATE POLICY audit_logs_owner_select ON public.audit_logs FOR SELECT
  USING (public.is_business_owner(business_id));

-- Tablas internas (webhook_events, outbox_jobs): sin políticas para authenticated/anon -> denegación total.
