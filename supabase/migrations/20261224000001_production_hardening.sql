-- ============================================================================
-- Inbly — Migración de Hardening para Producción
-- 1. Revocación de privilegios PUBLIC en funciones SECURITY DEFINER internas
-- 2. Columnas operativas faltantes (image_url, delivery_address, notes) y
--    tabla account_deletion_requests (cumplimiento Google Play & Ley 29733)
-- 3. Bucket Storage `product-images` aislado por business_id
-- 4. RPCs atómicas server-side: onboarding, pedidos multi-ítem con snapshot,
--    transición de estados, conciliación manual auditada, series de ventas y equipo
-- 5. Blindaje RLS de orders/order_items (mutaciones solo vía RPC o backend)
-- 6. Publicación Supabase Realtime para bandejas y pedidos en vivo
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Seguridad estricta en funciones SECURITY DEFINER internas
-- ----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.increment_usage_counter(uuid, text, text, integer)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.increment_usage_counter(uuid, text, text, integer)
  TO service_role;

REVOKE ALL ON FUNCTION public.claim_outbox_jobs(integer, integer)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_outbox_jobs(integer, integer)
  TO service_role;

-- ----------------------------------------------------------------------------
-- 2. Extensiones de esquema para operación real
-- ----------------------------------------------------------------------------
ALTER TABLE public.products
  ADD COLUMN IF NOT EXISTS image_url text;

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS customer_name text NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS customer_phone text,
  ADD COLUMN IF NOT EXISTS delivery_address text,
  ADD COLUMN IF NOT EXISTS notes text NOT NULL DEFAULT '';

CREATE TABLE IF NOT EXISTS public.account_deletion_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  user_email text,
  reason text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'requested'
    CHECK (status IN ('requested', 'processing', 'completed', 'failed')),
  requested_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);

ALTER TABLE public.account_deletion_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS deletion_requests_self_select ON public.account_deletion_requests;
CREATE POLICY deletion_requests_self_select ON public.account_deletion_requests
  FOR SELECT USING (user_id = auth.uid());

-- ----------------------------------------------------------------------------
-- 3. Supabase Storage para imágenes de catálogo aisladas por negocio
-- ----------------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'product-images',
  'product-images',
  false,
  5242880, -- 5 MB máx
  ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE
SET public = EXCLUDED.public,
    file_size_limit = EXCLUDED.file_size_limit,
    allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS product_images_member_select ON storage.objects;
CREATE POLICY product_images_member_select ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'product-images'
    AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    AND public.is_active_member(((storage.foldername(name))[1])::uuid)
  );

DROP POLICY IF EXISTS product_images_member_insert ON storage.objects;
CREATE POLICY product_images_member_insert ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'product-images'
    AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    AND public.is_active_member(((storage.foldername(name))[1])::uuid)
  );

DROP POLICY IF EXISTS product_images_member_update ON storage.objects;
CREATE POLICY product_images_member_update ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'product-images'
    AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    AND public.is_active_member(((storage.foldername(name))[1])::uuid)
  )
  WITH CHECK (
    bucket_id = 'product-images'
    AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    AND public.is_active_member(((storage.foldername(name))[1])::uuid)
  );

DROP POLICY IF EXISTS product_images_member_delete ON storage.objects;
CREATE POLICY product_images_member_delete ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'product-images'
    AND (storage.foldername(name))[1] ~* '^[0-9a-f-]{36}$'
    AND public.is_active_member(((storage.foldername(name))[1])::uuid)
  );

-- ----------------------------------------------------------------------------
-- 4. Blindaje RLS de orders y order_items (mutaciones solo vía RPC o backend)
-- ----------------------------------------------------------------------------
DROP POLICY IF EXISTS orders_tenant_all ON public.orders;
DROP POLICY IF EXISTS orders_tenant_select ON public.orders;
CREATE POLICY orders_tenant_select ON public.orders
  FOR SELECT TO authenticated
  USING (public.is_active_member(business_id));

DROP POLICY IF EXISTS order_items_tenant_all ON public.order_items;
DROP POLICY IF EXISTS order_items_tenant_select ON public.order_items;
CREATE POLICY order_items_tenant_select ON public.order_items
  FOR SELECT TO authenticated
  USING (public.is_active_member(business_id));

-- ----------------------------------------------------------------------------
-- 5. Helper interno de límite de cuota por plan activo del negocio
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_business_plan_limits(p_business_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_limits jsonb;
BEGIN
  SELECT p.limits
  INTO v_limits
  FROM public.subscriptions s
  JOIN public.plans p
    ON p.code = CASE
      WHEN s.state IN ('active', 'grace_period', 'canceled_pending_expiry')
           AND (s.expires_at IS NULL OR s.expires_at > now())
      THEN CASE
        WHEN s.base_plan_id = 'annual' THEN 'pro_annual'
        WHEN s.base_plan_id = 'monthly' THEN 'pro_monthly'
        ELSE 'free'
      END
      ELSE 'free'
    END
  WHERE s.business_id = p_business_id
  LIMIT 1;

  IF v_limits IS NULL THEN
    SELECT limits INTO v_limits FROM public.plans WHERE code = 'free' LIMIT 1;
  END IF;

  RETURN COALESCE(
    v_limits,
    '{"max_businesses":1,"max_users":1,"max_products":25,"max_auto_replies_month":100,"max_orders_month":50}'::jsonb
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_business_plan_limits(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_business_plan_limits(uuid) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 6. RPC: Onboarding atómico (crea perfil, negocio, membresía owner, horarios y plan free)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_business_with_owner(
  p_name text,
  p_business_type text DEFAULT 'restaurant',
  p_address text DEFAULT '',
  p_supports_pickup boolean DEFAULT true,
  p_supports_delivery boolean DEFAULT true,
  p_display_name text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_business_id uuid;
  v_clean_name text := trim(COALESCE(p_name, ''));
  v_profile_name text;
  v_day smallint;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '42501';
  END IF;

  IF char_length(v_clean_name) = 0 THEN
    RAISE EXCEPTION 'invalid_business_name' USING ERRCODE = '22023';
  END IF;

  v_profile_name := COALESCE(
    NULLIF(trim(COALESCE(p_display_name, '')), ''),
    'Propietario'
  );

  INSERT INTO public.profiles (id, display_name)
  VALUES (v_uid, v_profile_name)
  ON CONFLICT (id) DO UPDATE
  SET display_name = COALESCE(NULLIF(trim(p_display_name), ''), public.profiles.display_name);

  INSERT INTO public.businesses (name, business_type, settings)
  VALUES (
    v_clean_name,
    COALESCE(NULLIF(trim(p_business_type), ''), 'restaurant'),
    jsonb_build_object(
      'address', trim(COALESCE(p_address, '')),
      'supports_pickup', p_supports_pickup,
      'supports_delivery', p_supports_delivery,
      'onboarding_completed', true,
      'automation', jsonb_build_object(
        'enabled', true,
        'only_during_business_hours', true,
        'handoff_on_payment_evidence', true,
        'welcome_message', '¡Hola! Bienvenido a ' || v_clean_name || '. Te ayudo con nuestro catálogo, horarios y pedidos.'
      )
    )
  )
  RETURNING id INTO v_business_id;

  INSERT INTO public.business_members (business_id, user_id, role, status)
  VALUES (v_business_id, v_uid, 'owner', 'active');

  FOR v_day IN 0..6 LOOP
    INSERT INTO public.business_hours (business_id, weekday, open_at, close_at, is_closed)
    VALUES (v_business_id, v_day, '09:00', '21:00', false)
    ON CONFLICT (business_id, weekday) DO NOTHING;
  END LOOP;

  INSERT INTO public.categories (business_id, name, position)
  VALUES (v_business_id, 'General', 0);

  INSERT INTO public.subscriptions (
    business_id, owner_user_id, provider, product_id, base_plan_id, token_reference, state
  )
  VALUES (
    v_business_id, v_uid, 'google_play', 'free', 'free',
    'free-' || v_business_id::text, 'free'
  )
  ON CONFLICT (business_id) DO NOTHING;

  INSERT INTO public.audit_logs (business_id, actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    v_business_id, v_uid, 'business_created', 'business', v_business_id::text,
    jsonb_build_object('business_type', p_business_type)
  );

  RETURN v_business_id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_business_with_owner(text, text, text, boolean, boolean, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_business_with_owner(text, text, text, boolean, boolean, text) TO authenticated;

-- ----------------------------------------------------------------------------
-- 7. RPC: Creación atómica de pedido multi-ítem con precios recalculados en servidor
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.create_order_with_items(
  p_business_id uuid,
  p_customer_name text,
  p_fulfillment_type text,
  p_items jsonb,
  p_customer_phone text DEFAULT NULL,
  p_delivery_address text DEFAULT NULL,
  p_notes text DEFAULT '',
  p_conversation_id uuid DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order_id uuid;
  v_code text;
  v_total_minor integer := 0;
  v_item jsonb;
  v_product record;
  v_qty integer;
  v_limits jsonb;
  v_max_orders integer;
  v_period_key text := to_char(now() AT TIME ZONE 'America/Lima', 'YYYY-MM');
  v_used integer;
BEGIN
  IF v_uid IS NULL OR NOT public.is_active_member(p_business_id) THEN
    RAISE EXCEPTION 'forbidden_tenant' USING ERRCODE = '42501';
  END IF;

  IF p_items IS NULL OR jsonb_typeof(p_items) <> 'array' OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'order_items_required' USING ERRCODE = '22023';
  END IF;

  IF char_length(trim(COALESCE(p_customer_name, ''))) = 0 THEN
    RAISE EXCEPTION 'customer_name_required' USING ERRCODE = '22023';
  END IF;

  -- Validar cuota mensual de pedidos según plan activo
  v_limits := public.get_business_plan_limits(p_business_id);
  v_max_orders := COALESCE((v_limits->>'max_orders_month')::integer, 50);

  INSERT INTO public.usage_counters (business_id, metric, period_key, used)
  VALUES (p_business_id, 'orders', v_period_key, 1)
  ON CONFLICT (business_id, metric, period_key)
  DO UPDATE SET used = public.usage_counters.used + 1
  WHERE public.usage_counters.used < v_max_orders
  RETURNING used INTO v_used;

  IF v_used IS NULL THEN
    RAISE EXCEPTION 'plan_limit_reached' USING ERRCODE = 'P0001';
  END IF;

  v_code := 'PED-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6));

  INSERT INTO public.orders (
    business_id,
    conversation_id,
    code,
    state,
    fulfillment_type,
    customer_name,
    customer_phone,
    delivery_address,
    notes,
    currency,
    total_minor
  )
  VALUES (
    p_business_id,
    p_conversation_id,
    v_code,
    'awaiting_payment',
    CASE
      WHEN lower(COALESCE(p_fulfillment_type, '')) LIKE '%delivery%' THEN 'delivery'
      ELSE 'pickup'
    END,
    trim(p_customer_name),
    NULLIF(trim(COALESCE(p_customer_phone, '')), ''),
    NULLIF(trim(COALESCE(p_delivery_address, '')), ''),
    trim(COALESCE(p_notes, '')),
    'PEN',
    0
  )
  RETURNING id INTO v_order_id;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
  LOOP
    v_qty := COALESCE((v_item->>'quantity')::integer, 0);
    IF v_qty <= 0 OR v_qty > 500 THEN
      RAISE EXCEPTION 'invalid_item_quantity' USING ERRCODE = '22023';
    END IF;

    SELECT id, name, price_minor, active, available
    INTO v_product
    FROM public.products
    WHERE id = (v_item->>'product_id')::uuid
      AND business_id = p_business_id
    LIMIT 1;

    IF NOT FOUND OR NOT v_product.active OR NOT v_product.available THEN
      RAISE EXCEPTION 'product_unavailable' USING ERRCODE = 'P0001';
    END IF;

    INSERT INTO public.order_items (
      business_id, order_id, product_id, name_snapshot, unit_price_minor, quantity
    )
    VALUES (
      p_business_id, v_order_id, v_product.id, v_product.name, v_product.price_minor, v_qty
    );

    v_total_minor := v_total_minor + (v_product.price_minor * v_qty);
  END LOOP;

  UPDATE public.orders
  SET total_minor = v_total_minor, updated_at = now()
  WHERE id = v_order_id;

  INSERT INTO public.payment_attempts (
    business_id, order_id, provider, external_reference, amount_minor, currency, state
  )
  VALUES (
    p_business_id, v_order_id, 'culqi', 'PAY-' || v_code, v_total_minor, 'PEN', 'pending'
  );

  INSERT INTO public.audit_logs (business_id, actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    p_business_id, v_uid, 'order_created', 'order', v_order_id::text,
    jsonb_build_object('code', v_code, 'total_minor', v_total_minor)
  );

  RETURN v_order_id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_order_with_items(uuid, text, text, jsonb, text, text, text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_order_with_items(uuid, text, text, jsonb, text, text, text, uuid) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 8. RPC: Transición validada de estados de pedido + auditoría
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.transition_order_state(
  p_order_id uuid,
  p_next_state text,
  p_reason text DEFAULT NULL
)
RETURNS public.orders
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders;
  v_has_verified_payment boolean;
  v_allowed boolean := false;
BEGIN
  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'order_not_found' USING ERRCODE = 'P0002';
  END IF;

  IF v_uid IS NOT NULL AND NOT public.is_active_member(v_order.business_id) THEN
    RAISE EXCEPTION 'forbidden_tenant' USING ERRCODE = '42501';
  END IF;

  v_allowed := CASE v_order.state
    WHEN 'draft' THEN p_next_state IN ('confirmed', 'canceled')
    WHEN 'confirmed' THEN p_next_state IN ('awaiting_payment', 'preparing', 'canceled')
    WHEN 'awaiting_payment' THEN p_next_state IN ('paid', 'canceled')
    WHEN 'paid' THEN p_next_state IN ('preparing', 'canceled')
    WHEN 'preparing' THEN p_next_state IN ('ready', 'canceled')
    WHEN 'ready' THEN p_next_state IN ('fulfilled')
    ELSE false
  END;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'invalid_order_transition' USING ERRCODE = 'P0001';
  END IF;

  IF p_next_state = 'paid' THEN
    SELECT EXISTS (
      SELECT 1 FROM public.payment_attempts
      WHERE order_id = p_order_id
        AND state IN ('verified', 'reconciled_manually')
    ) INTO v_has_verified_payment;

    IF NOT v_has_verified_payment THEN
      RAISE EXCEPTION 'payment_verification_required' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE public.orders
  SET state = p_next_state, updated_at = now()
  WHERE id = p_order_id
  RETURNING * INTO v_order;

  INSERT INTO public.audit_logs (business_id, actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    v_order.business_id, v_uid, 'order_state_changed', 'order', p_order_id::text,
    jsonb_build_object('next_state', p_next_state, 'reason', COALESCE(p_reason, ''))
  );

  RETURN v_order;
END;
$$;

REVOKE ALL ON FUNCTION public.transition_order_state(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.transition_order_state(uuid, text, text) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- 9. RPC: Conciliación manual auditada (separada de verificación automática)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.reconcile_payment_manually(
  p_order_id uuid,
  p_reason text
)
RETURNS public.orders
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_order public.orders;
  v_clean_reason text := trim(COALESCE(p_reason, ''));
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '42501';
  END IF;

  IF char_length(v_clean_reason) < 3 THEN
    RAISE EXCEPTION 'reconciliation_reason_required' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_order FROM public.orders WHERE id = p_order_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'order_not_found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_active_member(v_order.business_id) THEN
    RAISE EXCEPTION 'forbidden_tenant' USING ERRCODE = '42501';
  END IF;

  UPDATE public.payment_attempts
  SET state = 'reconciled_manually',
      reconciled_by = v_uid,
      reconciliation_reason = v_clean_reason,
      verified_at = now()
  WHERE id = (
    SELECT id FROM public.payment_attempts
    WHERE order_id = p_order_id
    ORDER BY created_at DESC
    LIMIT 1
  );

  IF v_order.state IN ('confirmed', 'awaiting_payment') THEN
    UPDATE public.orders
    SET state = 'paid', updated_at = now()
    WHERE id = p_order_id
    RETURNING * INTO v_order;
  END IF;

  INSERT INTO public.audit_logs (business_id, actor_id, action, entity_type, entity_id, metadata)
  VALUES (
    v_order.business_id, v_uid, 'payment_reconciled_manually', 'order', p_order_id::text,
    jsonb_build_object('reason', v_clean_reason, 'amount_minor', v_order.total_minor)
  );

  RETURN v_order;
END;
$$;

REVOKE ALL ON FUNCTION public.reconcile_payment_manually(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.reconcile_payment_manually(uuid, text) TO authenticated;

-- ----------------------------------------------------------------------------
-- 10. RPC: Serie agregada real de ventas confirmadas para gráficos
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_sales_series(
  p_business_id uuid,
  p_granularity text DEFAULT 'daily'
)
RETURNS TABLE (bucket_label text, amount_minor bigint)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_tz text := 'America/Lima';
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_active_member(p_business_id) THEN
    RAISE EXCEPTION 'forbidden_tenant' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(NULLIF(timezone, ''), 'America/Lima')
  INTO v_tz
  FROM public.businesses
  WHERE id = p_business_id;

  IF p_granularity = 'weekly' THEN
    RETURN QUERY
    WITH buckets AS (
      SELECT generate_series(3, 0, -1) AS idx
    )
    SELECT
      CASE WHEN b.idx = 0 THEN 'Actual' ELSE 'Sem ' || (4 - b.idx)::text END AS bucket_label,
      COALESCE(SUM(o.total_minor), 0)::bigint AS amount_minor
    FROM buckets b
    LEFT JOIN public.orders o
      ON o.business_id = p_business_id
     AND o.state IN ('paid', 'preparing', 'ready', 'fulfilled')
     AND (o.created_at AT TIME ZONE v_tz)::date
         BETWEEN ((now() AT TIME ZONE v_tz)::date - (b.idx * 7 + 6))
             AND ((now() AT TIME ZONE v_tz)::date - (b.idx * 7))
    GROUP BY b.idx
    ORDER BY b.idx DESC;
  ELSE
    RETURN QUERY
    WITH buckets AS (
      SELECT generate_series(6, 0, -1) AS idx
    )
    SELECT
      CASE WHEN b.idx = 0 THEN 'Hoy'
           ELSE to_char((now() AT TIME ZONE v_tz)::date - b.idx, 'Dy')
      END AS bucket_label,
      COALESCE(SUM(o.total_minor), 0)::bigint AS amount_minor
    FROM buckets b
    LEFT JOIN public.orders o
      ON o.business_id = p_business_id
     AND o.state IN ('paid', 'preparing', 'ready', 'fulfilled')
     AND (o.created_at AT TIME ZONE v_tz)::date = ((now() AT TIME ZONE v_tz)::date - b.idx)
    GROUP BY b.idx
    ORDER BY b.idx DESC;
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.get_sales_series(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_sales_series(uuid, text) TO authenticated;

-- ----------------------------------------------------------------------------
-- 11. Publicación Supabase Realtime (bandejas y pedidos en tiempo real)
-- ----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
    EXCEPTION WHEN duplicate_object THEN NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
    EXCEPTION WHEN duplicate_object THEN NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.orders;
    EXCEPTION WHEN duplicate_object THEN NULL;
    END;
    BEGIN
      ALTER PUBLICATION supabase_realtime ADD TABLE public.payment_attempts;
    EXCEPTION WHEN duplicate_object THEN NULL;
    END;
  END IF;
END $$;
