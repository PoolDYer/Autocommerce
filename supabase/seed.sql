-- ============================================================================
-- AutoCommerce — Seed ficticio local (SOLO DATOS SINTÉTICOS DEMO)
-- Prohibido incluir datos personales reales, teléfonos reales o credenciales.
-- ============================================================================

INSERT INTO public.plans (code, active, limits) VALUES
  ('free', true, '{"max_businesses":1,"max_users":1,"max_active_products":20,"max_monthly_auto_replies":50,"max_monthly_orders":30}'::jsonb),
  ('pro_monthly', true, '{"max_businesses":1,"max_users":3,"max_active_products":200,"max_monthly_auto_replies":500,"max_monthly_orders":300}'::jsonb),
  ('pro_annual', true, '{"max_businesses":1,"max_users":3,"max_active_products":200,"max_monthly_auto_replies":500,"max_monthly_orders":300}'::jsonb)
ON CONFLICT (code) DO NOTHING;

-- Dos negocios ficticios en Ayacucho para pruebas multiempresa
INSERT INTO public.businesses (id, name, business_type, timezone, currency) VALUES
  ('11111111-1111-1111-1111-111111111111', 'Sabor Huamanga (DEMO)', 'restaurant', 'America/Lima', 'PEN'),
  ('22222222-2222-2222-2222-222222222222', 'Repostería Wari (DEMO)', 'bakery', 'America/Lima', 'PEN')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.categories (id, business_id, name, position) VALUES
  ('11111111-aaaa-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Hamburguesas', 1),
  ('11111111-bbbb-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', 'Bebidas', 2),
  ('22222222-aaaa-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', 'Tortas', 1)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.products (id, business_id, category_id, name, description, price_minor, active, available) VALUES
  ('11111111-0001-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '11111111-aaaa-1111-1111-111111111111', 'Hamburguesa Clásica Huamanga', 'Carne artesanal 150g y papas fritas', 1800, true, true),
  ('11111111-0002-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111', '11111111-bbbb-1111-1111-111111111111', 'Chicha Morada 1 Litro', 'Maíz morado preparado al día', 1200, true, true),
  ('22222222-0001-2222-2222-222222222222', '22222222-2222-2222-2222-222222222222', '22222222-aaaa-2222-2222-222222222222', 'Torta Tres Leches (DEMO)', 'Porción familiar 8 tajadas', 5500, true, true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.business_faqs (business_id, question, answer, active) VALUES
  ('11111111-1111-1111-1111-111111111111', '¿Aceptan Yape o Plin?', 'Sí, mediante enlace de pago verificado o conciliación manual confirmada por el local.', true),
  ('11111111-1111-1111-1111-111111111111', '¿Cuánto demora el recojo?', 'Aproximadamente 15 a 20 minutos tras confirmar el pedido.', true);
