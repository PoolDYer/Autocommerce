# Operación, Observabilidad y Recuperación — AutoCommerce

## 1. Métricas operativas objetivo (Fases 7–10)

- Tasa de éxito de webhooks (WhatsApp, PSP, RTDN).
- Latencia de respuesta automatizada (p50 / p95).
- Jobs en `outbox_jobs` en estado `failed` o `dead_letter`.
- Consumo mensual por negocio (respuestas automáticas, pedidos, llamadas IA, almacenamiento).
- Discrepancias entre pagos reportados y verificación autoritativa.
- Suscripciones activas, en gracia, canceladas y revocadas.

## 2. Control de costos y cuotas (Free Tier → Pro)

- Alertas internas al **60%**, **80%** y **90%** de cuotas de Supabase (500 MB DB, 1 GB Storage, 500k Edge Function invocations, 5 GB egress), mensajería y presupuesto de IA.
- Interruptor global por proveedor (`whatsapp`, `payments`, `ai`) y por negocio para pausar automatización ante anomalías o límites de gasto.
- En Supabase Free: realizar backups manuales cifrados y probar restauración periódicamente; migrar a Supabase Pro antes de depender de SLAs o backups automáticos en producción.

## 3. Respuesta ante incidentes

1. Activar interruptor de pausa del proveedor o negocio afectado.
2. Revocar y rotar inmediatamente cualquier credencial comprometida en secretos del backend.
3. Revisar `audit_logs` y `webhook_events` usando `correlation_id`.
4. Conciliar pedidos o pagos afectados antes de reactivar el canal.
5. Comunicar a comercios/autoridades según obligaciones aplicables (Ley N.º 29733).
