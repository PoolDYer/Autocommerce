# Roadmap de Implementación — AutoCommerce

> Regla de ejecución: cada fase con verificación local automatizada, separación estricta `DEMO/Mock` vs `Sandbox` vs `Producción`, y sin activar credenciales ni cargos reales sin aprobación expresa del propietario.

| Fase | Nombre | Estado | Entregable principal |
|---|---|---|---|
| Fase 0 | Validación y decisiones de producto | Completada en docs / Entrevistas de campo pendientes | Matriz de alcance, riesgos, dependencias externas y 10 docs técnicos |
| Fase 1 | Proyecto base y sistema de diseño | Completada y verificada | Monolito Modular + Clean Architecture (`app/`), Material 3 claro/oscuro, Riverpod, GoRouter, 5 destinos y Architecture Fitness Tests |
| Fase 2 | Base de datos, autenticación y aislamiento | Código SQL/RLS listo · Ejecución local pendiente de `supabase` CLI | Migración 22 tablas con FK compuestas, RLS estricto, RPCs atómicas (`supabase/migrations/`), `seed.sql` ficticio y pruebas `rls_isolation_test.sql` |
| Fase 3 | Catálogo, configuración y pedidos manuales | Completada en modo DEMO local | CRUD catálogo/cuota Free, FAQ editable en negocio y creación de pedidos manuales con snapshots de precio en céntimos (`Money` VO) |
| Fase 4 | Simulación de conversaciones y automatización | Completada y verificada en modo DEMO local | Motor determinista P0 (13 intenciones), defensa prompt injection, simulador de cliente en app, creación automática de pedido y handoff humano |
| Fase 5 | WhatsApp oficial en pruebas | Adaptador y Edge Function listos · Bloqueada por credenciales Meta | `whatsapp-webhook` (GET verify + HMAC-SHA256 POST + ventana 24h) + `ChannelGateway` port |
| Fase 6 | Cobros sandbox y conciliación | Simulador y Edge Function listos · Bloqueada por llaves Culqi sandbox | `payment-webhook`, `VerifyProviderPaymentUseCase` (monto exacto vs discrepancia → `manual_review`) y conciliación manual auditada |
| Fase 7 | Notificaciones, jobs y reportes | Worker/Outbox y reportes listos · Bloqueada por proyecto Firebase | `outbox-worker` (reclamo atómico, backoff exponencial, DLQ, push FCM sanitizado), `InMemoryOutboxProcessor` y reportes |
| Fase 8 | Free, mensual y anual con Google Play | UI DEMO, cuotas y Edge Functions listos · Bloqueada por Play Console / License Testers | `billing-verify`, `billing-rtdn`, `PlanQuotaPolicy` dinámica y simulación de cambio de plan DEMO |
| Fase 9 | Hardening, calidad y publicación interna | Pruebas locales + Architecture Fitness Tests en verde · Falta keystore release | 30 pruebas automatizadas, formato/análisis estático estricto y APK debug probado en emulador Android |
| Fase 10 | Piloto y lanzamiento | Bloqueada (requiere aprobaciones externas y entrevistas en Ayacucho) | Piloto 3–5 comercios en Ayacucho, monitoreo y decisión comercial |

## Bloqueos externos pendientes de decisión/credenciales del propietario

1. Instalar `supabase` CLI y `deno` en el equipo Windows para ejecutar `supabase start` y `supabase test db` contra Docker local.
2. Credenciales sandbox de terceros: Meta for Developers (número de prueba WhatsApp), Culqi Sandbox, Firebase (FCM pruebas) y Google Play Console (producto `pro_subscription` + License Testers).
3. Validación de campo (10–15 entrevistas a negocios en Ayacucho) y confirmación del `applicationId` definitivo (`pe.autocommerce.app` es provisional) y keystore de firma release.
