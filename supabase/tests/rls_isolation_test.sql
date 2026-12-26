-- ============================================================================
-- Pruebas de aislamiento multiempresa, RLS y hardening RPC (Producción)
-- Ejecutar localmente contra Supabase desechable: `supabase test db`
-- ============================================================================

BEGIN;

-- 1. Verificar que una clave foránea compuesta impide vincular producto del Negocio A
--    con una categoría del Negocio B (integridad a nivel de motor SQL).
DO $$
BEGIN
  INSERT INTO public.products (business_id, category_id, name, price_minor)
  VALUES (
    '11111111-1111-1111-1111-111111111111',
    '22222222-aaaa-2222-2222-222222222222',
    'Intento Cross-Tenant',
    1000
  );
  RAISE EXCEPTION 'ERROR: La FK compuesta debió rechazar la referencia cruzada entre negocios.';
EXCEPTION WHEN foreign_key_violation THEN
  -- Esperado: relación cruzada rechazada.
END $$;

-- 2. Verificar que anon no puede leer productos, pedidos, webhooks ni suscripciones,
--    ni invocar funciones SECURITY DEFINER internas.
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count FROM public.products;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'ERROR: anon leyó % filas en products', v_count;
  END IF;

  SELECT count(*) INTO v_count FROM public.subscriptions;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'ERROR: anon leyó % filas en subscriptions', v_count;
  END IF;

  SELECT count(*) INTO v_count FROM public.webhook_events;
  IF v_count <> 0 THEN
    RAISE EXCEPTION 'ERROR: anon leyó % filas en webhook_events', v_count;
  END IF;

  BEGIN
    PERFORM * FROM public.claim_outbox_jobs(5, 60);
    RAISE EXCEPTION 'ERROR: anon NO debe poder ejecutar claim_outbox_jobs';
  EXCEPTION WHEN insufficient_privilege THEN
    -- Esperado
  END;

  BEGIN
    PERFORM public.increment_usage_counter('11111111-1111-1111-1111-111111111111', 'auto_replies', '2026-12', 10);
    RAISE EXCEPTION 'ERROR: anon NO debe poder ejecutar increment_usage_counter';
  EXCEPTION WHEN insufficient_privilege THEN
    -- Esperado
  END;
END $$;
RESET ROLE;

-- 3. Verificar que authenticated tampoco puede invocar RPCs internas de service_role
--    ni insertar/modificar pedidos directamente saltándose las RPCs validadas.
SET LOCAL ROLE authenticated;
DO $$
BEGIN
  BEGIN
    PERFORM * FROM public.claim_outbox_jobs(5, 60);
    RAISE EXCEPTION 'ERROR: authenticated NO debe poder ejecutar claim_outbox_jobs';
  EXCEPTION WHEN insufficient_privilege THEN
    -- Esperado
  END;

  BEGIN
    PERFORM public.increment_usage_counter('11111111-1111-1111-1111-111111111111', 'orders', '2026-12', 10);
    RAISE EXCEPTION 'ERROR: authenticated NO debe poder ejecutar increment_usage_counter';
  EXCEPTION WHEN insufficient_privilege THEN
    -- Esperado
  END;

  BEGIN
    INSERT INTO public.orders (business_id, code, state, total_minor)
    VALUES ('11111111-1111-1111-1111-111111111111', 'PED-HACK', 'paid', 0);
    RAISE EXCEPTION 'ERROR: authenticated NO debe poder insertar directo en orders';
  EXCEPTION WHEN insufficient_privilege THEN
    -- Esperado (RLS deniega INSERT directo)
  END;
END $$;
RESET ROLE;

-- 4. Verificar límite atómico de cuota server-side bajo service_role.
SET LOCAL ROLE service_role;
DO $$
DECLARE
  v_used integer;
BEGIN
  SELECT public.increment_usage_counter('11111111-1111-1111-1111-111111111111', 'auto_replies', '2026-12', 1) INTO v_used;
  IF v_used <> 1 THEN
    RAISE EXCEPTION 'ERROR: contador esperado = 1, obtenido = %', v_used;
  END IF;

  BEGIN
    PERFORM public.increment_usage_counter('11111111-1111-1111-1111-111111111111', 'auto_replies', '2026-12', 1);
    RAISE EXCEPTION 'ERROR: debió lanzar plan_limit_reached al exceder cuota';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'plan_limit_reached' THEN
      RAISE;
    END IF;
  END;
END $$;
RESET ROLE;

ROLLBACK;
