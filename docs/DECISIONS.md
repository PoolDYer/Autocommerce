# Registro de Decisiones de Arquitectura y Producto (ADR)

| ID | Fecha | Decisión | Motivo | Estado |
|---|---|---|---|---|
| ADR-001 | 2026-12-22 | Usar Flutter + Dart con Riverpod y GoRouter (estructura feature-first en `app/`) | Base de código mantenible, Android primero, separación clara de estado y rutas | Aprobada (Plan Maestro) |
| ADR-002 | 2026-12-22 | Usar Supabase (PostgreSQL + RLS, Auth, Storage, Edge Functions TS/Deno, Outbox + Cron) sin servidor adicional | Minimiza costo operativo con Free Tier y garantiza aislamiento multiempresa a nivel de DB | Aprobada (Plan Maestro) |
| ADR-003 | 2026-12-22 | Almacenar todos los importes monetarios en enteros (`price_minor`, `total_minor` en céntimos PEN) | Evita errores de redondeo de punto flotante en cálculos de pedidos y pagos | Aprobada (Plan Maestro) |
| ADR-004 | 2026-12-22 | Usar `pe.autocommerce.app` como `applicationId` provisional en Android | Válido para compilar y probar en Fase 1; debe confirmarse marca/disponibilidad antes de Play Console | Provisional |
| ADR-005 | 2026-12-22 | Segmento inicial recomendado para demo y piloto: restaurantes locales de Ayacucho que venden por WhatsApp | Permite demostrar el flujo completo consulta → catálogo → pedido → cobro con catálogo estable | Propuesta (sujeta a entrevistas) |
| ADR-006 | 2026-12-22 | Mantener adaptadores `Fake` en `local` con etiqueta visible `DEMO` antes de conectar Supabase/Meta/Culqi/Play | Permite desarrollo y demostración E2E con S/ 0 de infraestructura y sin exponer datos reales | Aprobada (Plan Maestro) |
| ADR-007 | 2026-12-22 | Configurar Gradle Wrapper `9.4.1-bin` en `app/android/gradle/wrapper/gradle-wrapper.properties` | Compatibilidad directa con JDK 25 / Android Studio JBR 25.0.4.1 instalado en el equipo Windows | Aprobada (Verificada con `assembleDebug`) |
