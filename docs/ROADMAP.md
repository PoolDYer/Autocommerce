# Roadmap de Implementación — Inbly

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
3. Validación de campo (10–15 entrevistas a negocios en Ayacucho) y confirmación final de disponibilidad comercial de `pe.inbly.app` y keystore de firma release.

## Interfaz de la demo · 2026-12-22 / 2026-12-23

- Se rediseñaron las 16 pantallas y se añadieron filtros de cobro y entrega. En teléfonos, la pestaña de conversaciones se llama «Chats».
- Las pruebas de interfaz cubren la persistencia de filtros, la búsqueda y la navegación en modo oscuro a 320 px lógicos con texto ampliado y movimiento reducido.
- Pendiente para producción — sustituir las series ilustrativas de ventas por agregados por fecha del servidor y validar la interfaz en dispositivos físicos con TalkBack.
- Segunda revisión visual — Inicio muestra pedidos recientes, gráficos de línea o barras y accesos a pedidos y chats. La prueba del gráfico cubre la selección, el cambio de vista y el retorno al importe actual de cero soles.
- Inbly incorpora iconos de Android, arranque con la firma de marca y un selector de tema persistente. La transición de arranque respeta el ajuste de movimiento reducido.
- Tercera revisión UX/UI y marca (2026-12-23) — Se alinearon paquete Dart (`inbly`), `applicationId`/`namespace` Android (`pe.inbly.app`), `MainActivity.kt`, configuración IDE y Supabase a la marca **Inbly**. Se rediseñó `InblyLaunch` y el arranque nativo Android con fondo degradado petróleo-esmeralda, auras luminosas, anillos orbitales y barra de progreso de marca; se añadieron transiciones interactivas (swipe horizontal entre pestañas, dock inferior deslizable, retroceso interactivo desde borde izquierdo, Hero en pedidos/chats, filtros direccionales y tarjetas con brillo táctil en el punto de contacto).
- Auditoría y optimización de fluidez (2026-12-24) — Se separó el arranque en capa estática cacheada (`drawRawPoints` + `RepaintBoundary`) y capa dinámica ligera (~10 llamadas/frame sin `saveLayer`), se precargan miniaturas locales durante el arranque, `BranchSwitcher` pasó a arrastre por `ValueNotifier` sin `setState` con retorno elástico suave y `RepaintBoundary` por pestaña, las rutas eliminaron el blur de `BoxShadow` por borde degradado lineal, `TactileCard` evita pulsaciones falsas al hacer scroll y se añadieron selectores Riverpod + `cacheExtent` en listas.
- Endurecimiento integral a producción (2026-12-24) — Se creó migración `20261224000001_production_hardening.sql` (revocación `PUBLIC` en RPCs `SECURITY DEFINER`, bucket Storage `product-images` aislado por tenant, RPCs transaccionales de onboarding, pedidos multi-ítem con snapshot, transición de estado, conciliación manual auditada y series de ventas reales, y publicación Realtime). Se completaron las 10 Edge Functions de `docs/API.md` + tests Deno. En Flutter se implementó `SupabaseModuleFactory` (11 adaptadores reales + `GooglePlayBillingGateway`), CRUD completo de catálogo/categorías/fotos, pedidos multi-ítem, edición de horarios/FAQs/bienvenida, exportación CSV real, eliminación de cuenta, links legales, sanitización PII en `Observability` y gating estricto de controles DEMO. En Android se añadieron `INTERNET`, `POST_NOTIFICATIONS`, `networkSecurityConfig`, `allowBackup=false`, deep links `inbly://`, `proguard-rules.pro`, R8/ProGuard y carga condicional de `key.properties`.
