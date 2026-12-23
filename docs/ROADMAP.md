# Roadmap de Implementación — AutoCommerce

> Regla de ejecución: una fase a la vez, con revisión humana, pruebas verificadas y commit limpio antes de avanzar a la siguiente.

| Fase | Nombre | Estado | Entregable principal |
|---|---|---|---|
| Fase 0 | Validación y decisiones de producto | Completada (documentación base) / Entrevistas de campo pendientes | Matriz de alcance, riesgos, dependencias externas y docs técnicos |
| Fase 1 | Proyecto base y sistema de diseño | Completada y verificada (22/12/2026) | App Flutter Android (`app/`), Material 3 (claro/oscuro), Riverpod, GoRouter (`refreshListenable`), 5 destinos, fakes DEMO, 14 tests y APK debug verificado |
| Fase 2 | Base de datos, autenticación y aislamiento | Pendiente (requiere Supabase CLI/Docker local o staging aprobado) | Migraciones SQL, seed, RLS multiempresa, Auth + Onboarding y pruebas cross-tenant |
| Fase 3 | Catálogo, configuración y pedidos manuales | Pendiente | CRUD catálogo/variantes, horarios, FAQ, pedidos con snapshot y totales server-side |
| Fase 4 | Simulación de conversaciones y automatización | Pendiente | Motor determinista P0, `ChannelProvider`/`AiProvider` Fake, simulador, outbox y handoff |
| Fase 5 | WhatsApp oficial en pruebas | Pendiente (requiere app Meta y número de prueba) | Webhook GET/POST verificado, deduplicación, ventana 24h y envío de pruebas |
| Fase 6 | Cobros sandbox y conciliación | Pendiente (requiere credenciales Culqi sandbox) | `PaymentProvider`, checkout seguro, reconciliación autoritativa y conciliación manual |
| Fase 7 | Notificaciones, jobs y reportes | Pendiente (requiere Firebase pruebas) | Worker outbox con locking/DLQ, FCM sin datos sensibles y reportes básicos |
| Fase 8 | Free, mensual y anual con Google Play | Pendiente (requiere Play Console / License Testers) | Play Billing (`pro_subscription`), `billing-verify`, RTDN y cuotas server-side |
| Fase 9 | Hardening, calidad y publicación interna | Pendiente | Auditoría seguridad/privacidad, restauración de backups y AAB firmado para pista interna |
| Fase 10 | Piloto y lanzamiento | Pendiente (requiere aprobaciones externas) | Piloto 3–5 comercios en Ayacucho, métricas y decisión comercial |

## Bloqueos y requisitos de entorno detectados (22/12/2026)

1. `flutter doctor` reporta licencias de Android SDK pendientes (`flutter doctor --android-licenses`).
2. `supabase` CLI y `deno` aún no están instalados en el PATH del equipo Windows (Docker Desktop sí está instalado: v29.1.2). Serán necesarios al iniciar Fase 2.
3. Validación de campo (10–15 entrevistas a negocios en Ayacucho) pendiente de ejecución por el propietario.
4. Identificador de paquete definitivo (`pe.autocommerce.app` es provisional) y nombre comercial por confirmar antes de vincular Google Play Console.
