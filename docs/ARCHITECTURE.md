# Arquitectura Técnica — AutoCommerce

## 1. Visión general

AutoCommerce es una plataforma SaaS B2B multiempresa con cliente móvil Android en **Flutter + Dart** y backend gestionado sobre **Supabase (PostgreSQL + RLS + Auth + Storage + Edge Functions en TypeScript/Deno + Outbox/Cron)**.

```mermaid
flowchart LR
    APP[Flutter Android<br/>Riverpod + GoRouter] --> AUTH[Supabase Auth]
    APP --> DB[(PostgreSQL + RLS)]
    APP --> EF[Supabase Edge Functions]
    EF --> DB
    DB --> ST[Supabase Storage]
    WA[WhatsApp Cloud API] <--> EF
    EF --> AI[AiProvider Opcional<br/>Fake / Gemini dev / Paid prod]
    EF <--> PSP[PaymentProvider<br/>Fake / Culqi Sandbox]
    PLAY[Google Play Billing] --> APP
    PLAY --> RTDN[Pub/Sub RTDN] --> EF
    EF --> GP[Google Play Developer API]
    CRON[Supabase Cron] --> EF
    EF --> FCM[Firebase Cloud Messaging] --> APP
```

## 2. Arquitectura móvil (`app/`)

Organización **feature-first**:

- `lib/app/`: `AutoCommerceApp`, proveedores raíz y shell de navegación de 5 destinos (`Inicio`, `Conversaciones`, `Pedidos`, `Catálogo`, `Negocio`).
- `lib/core/config/`: `AppConfig` y `AppEnvironment` (`local`, `staging`, `prod`), configurados exclusivamente mediante `--dart-define` con variables públicas.
- `lib/core/theme/`: sistema de diseño Material 3 propio (`AppTheme`, `AppColors`, tipografía escalable, contraste accesible, soporte de pantallas pequeñas).
- `lib/core/routing/`: `GoRouter` con `StatefulShellRoute.indexedStack` y rutas tipadas para subpantallas.
- `lib/core/errors/`: jerarquía de errores de dominio y utilidades de formato seguro (incluyendo `MoneyFormatter` sobre enteros en céntimos).
- `lib/shared/`: widgets reutilizables (`DemoModeBanner`, `AsyncStateView`, `StatusBadge`, `MetricCard`, `SectionHeader`, estados vacío/error/sin conexión/límite).
- `lib/features/<feature>/`:
  - `domain/` (modelos inmutables e interfaces de repositorio cuando corresponde)
  - `data/` (implementaciones `Fake*Repository` para Fase 1/tests y posteriormente `Supabase*Repository`)
  - `presentation/` (pantallas, controladores Riverpod y componentes de UI)

## 3. Separación de modos de integración

Toda integración externa se abstrae detrás de interfaces con tres perfiles estrictamente separados:

1. **Mock / Fake (`local`):** sin red externa, determinista, datos ficticios etiquetados `DEMO`, usado en Fase 1, simulador de Fase 4 y pruebas automatizadas.
2. **Sandbox (`staging`):** número de prueba de WhatsApp Cloud API, Culqi Sandbox y Google Play License Testers sin dinero real ni clientes reales.
3. **Producción (`prod`):** bloqueado hasta superar Fase 9/10, auditoría de seguridad, aprobaciones de terceros y autorización explícita del propietario.

## 4. Principios invariantes

- **Aislamiento multiempresa:** todo recurso comercial lleva `business_id` obligatorio, FK compuestas y RLS estricto.
- **Servidor como fuente de verdad:** precios, cálculo de totales, verificación de pagos, cuotas y derechos de suscripción se ejecutan y validan en servidor.
- **Dinero en enteros:** importes almacenados y calculados en céntimos (`int`, PEN); prohibido usar `double` para aritmética monetaria.
- **Procesamiento asíncrono durable:** webhooks responden rápido tras registrar `webhook_events` y encolar `outbox_jobs`; workers reclaman trabajos de forma atómica con reintentos exponenciales y dead-letter.
- **IA acotada:** la IA interpreta o redacta; nunca accede directamente a SQL, precios, pagos ni envíos sin herramientas validadas por esquema.
