# Diseño de Base de Datos y Multiempresa — AutoCommerce

> Las migraciones SQL definitivas se implementan y prueban en **Fase 2** (`supabase/migrations/`). Nunca aplicar cambios manuales ad-hoc en dashboard ni ejecutar `db reset` contra entornos remotos.

## 1. Modelo relacional (22 tablas base)

### Identidad y multiempresa
- `profiles (id PK FK auth.users, display_name, created_at)`
- `businesses (id PK, name, business_type, status, timezone DEFAULT 'America/Lima', currency DEFAULT 'PEN', settings jsonb, created_at)`
- `business_members (business_id, user_id, role CHECK ('owner','operator'), status CHECK ('active','invited','suspended'), PK(business_id, user_id))`
- `business_hours (id PK, business_id, weekday 0..6, open_at, close_at, is_closed)`
- `business_faqs (id PK, business_id, question, answer, active)`

### Catálogo
- `categories (id PK, business_id, name, position, UNIQUE(business_id, id))`
- `products (id PK, business_id, category_id, name, description, price_minor integer CHECK >= 0, active, available, UNIQUE(business_id, id))`
- `product_variants (id PK, business_id, product_id, name, price_minor integer CHECK >= 0, availability)`

### Clientes, canales y mensajería
- `customers (id PK, business_id, channel, external_contact_id, contact_data jsonb, UNIQUE(business_id, channel, external_contact_id), UNIQUE(business_id, id))`
- `channel_connections (id PK, business_id, provider, external_account_id, status, secret_reference, UNIQUE(business_id, id))`
- `conversations (id PK, business_id, customer_id, connection_id, state CHECK ('bot_active','human_handoff','closed'), last_inbound_at, UNIQUE(business_id, id))`
- `messages (id PK, business_id, conversation_id, external_message_id, direction CHECK ('inbound','outbound'), sender_type, body, status, sent_at)`

### Pedidos y cobros
- `orders (id PK, business_id, customer_id, state, total_minor integer CHECK >= 0, currency DEFAULT 'PEN', fulfillment_type, notes, created_at, UNIQUE(business_id, id))`
- `order_items (id PK, business_id, order_id, product_id, quantity integer CHECK > 0, unit_price_minor integer CHECK >= 0, name_snapshot text)`
- `payment_attempts (id PK, business_id, order_id, provider, reference, amount_minor integer CHECK >= 0, currency DEFAULT 'PEN', state, verified_at, reconciled_by, reconciliation_reason)`

### Asincronía, planes, notificaciones y auditoría
- `webhook_events (id PK, provider, connection_id, event_key, payload_hash, state, occurred_at, UNIQUE(provider, event_key))`
- `outbox_jobs (id PK, business_id, type, idempotency_key, payload jsonb, attempts, max_attempts, run_after, locked_until, state, last_error, UNIQUE(idempotency_key))`
- `plans (id PK, code UNIQUE, active, limits jsonb)`
- `subscriptions (id PK, business_id, owner_user_id, provider, product_id, base_plan_id, token_reference UNIQUE, state, current_period_start, expires_at)`
- `usage_counters (business_id, metric, period_key, used integer CHECK >= 0, PK(business_id, metric, period_key))`
- `device_tokens (id PK, user_id, token_reference, installation_id, enabled, updated_at)`
- `audit_logs (id PK, business_id, actor_id, action, entity_type, entity_id, metadata jsonb, created_at)`

## 2. Integridad y aislamiento (RLS)

1. **Claves foráneas compuestas `(business_id, entity_id)`** en `products → categories`, `conversations → customers/channel_connections`, `messages → conversations`, `orders → customers`, `order_items → orders`, `payment_attempts → orders`, impidiendo referencias cruzadas entre empresas a nivel de motor SQL.
2. **RLS activado en todas las tablas** con denegación por defecto.
3. **Funciones auxiliares estables:** `is_active_member(business_id)` y `is_business_owner(business_id)`.
4. **Separación de privilegios:**
   - `operator` no puede leer ni modificar `subscriptions`, `channel_connections.secret_reference`, ni administrar `business_members`.
   - `webhook_events`, `outbox_jobs` y secretos de integración no son accesibles directamente desde el cliente autenticado.
   - `usage_counters` solo se incrementa mediante funciones RPC atómicas con control de cuota.
5. **Timestamps:** almacenados en `timestamptz` (UTC); formateados en cliente/reportes en `America/Lima`.
