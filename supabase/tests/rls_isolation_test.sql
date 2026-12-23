-- ============================================================================
-- Pruebas de aislamiento multiempresa y RLS (Fase 2)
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

-- 2. Verificar que anon no puede leer productos, pedidos, webhooks ni suscripciones.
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
END $$;
RESET ROLE;

-- 3. Verificar límite atómico de cuota server-side (increment_usage_counter).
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

ROLLBACK;
