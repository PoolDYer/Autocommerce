# Contrato de APIs y Máquinas de Estado — AutoCommerce

## 1. Edge Functions (Supabase / TypeScript Deno)

| Endpoint | Método | Autenticación | Propósito |
|---|---|---|---|
| `/functions/v1/whatsapp-webhook` | GET / POST | Verify token / Firma Meta | Verificación y registro idempotente de mensajes/estados |
| `/functions/v1/payment-webhook` | POST | Firma/validación PSP + consulta API | Recepción de eventos de cobro y reconciliación autoritativa |
| `/functions/v1/send-message` | POST | JWT + rol o servicio interno | Envío autorizado manual o automatizado respetando ventana 24h |
| `/functions/v1/order-command` | POST | JWT + rol o servicio interno | Creación de borrador, confirmación con snapshot y cambios de estado |
| `/functions/v1/create-payment` | POST | JWT + rol o servicio interno | Generación transaccional de intento de pago sandbox/autorizado |
| `/functions/v1/payment-status` | POST | JWT + rol o servicio interno | Consulta y reconciliación de intento pendiente |
| `/functions/v1/billing-verify` | POST | JWT (solo Owner) | Validación de `purchaseToken` con Google Play + acknowledgement |
| `/functions/v1/billing-rtdn` | POST | OIDC Pub/Sub verificado | Procesamiento de notificaciones de suscripción en tiempo real |
| `/functions/v1/outbox-worker` | POST | Secreto/servicio interno (Cron) | Reclamo atómico de jobs, reintentos exponenciales y dead-letter |
| `/functions/v1/account-deletion` | POST | JWT + confirmación explícita | Solicitud y orquestación de eliminación de cuenta y datos |

## 2. Reglas transversales de contrato

- Respuestas JSON con `correlation_id` y códigos de error seguros (sin stack traces ni secretos).
- Cabecera `Idempotency-Key` obligatoria en comandos sensibles (`order-command`, `create-payment`, `send-message`, `billing-verify`).
- Validación estricta de esquemas y tamaños máximos de payload.

## 3. Máquinas de estado

### Pedidos (`orders.state`)
- `draft` → `confirmed` | `canceled`
- `confirmed` → `awaiting_payment` | `preparing` | `canceled`
- `awaiting_payment` → `paid` | `canceled`
- `paid` → `preparing` | `canceled` *(requiere gestión manual de devolución)*
- `preparing` → `ready` | `canceled`
- `ready` → `fulfilled`
- Estados terminales: `fulfilled`, `canceled`

### Pagos (`payment_attempts.state`)
- `pending` → `verified` | `expired` | `failed` | `manual_review` | `reconciled_manually`
- `manual_review` → `verified` | `reconciled_manually` | `failed`
- `verified` → `refunded`
- `reconciled_manually` → `refunded`

### Suscripciones (`subscriptions.state`)
- `free` (por defecto sin producto de Play)
- `pending` → `active` | `canceled`
- `active` → `grace_period` | `on_hold` | `canceled_pending_expiry` | `revoked` | `expired`
- `grace_period` / `on_hold` → `active` | `expired` | `revoked`
- `canceled_pending_expiry` → `active` (recuperada) | `expired`
