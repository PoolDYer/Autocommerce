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

## 2. Arquitectura móvil (`app/`) — Monolito Modular + Clean Architecture + SOLID

Organización **feature-first por contextos acotados (Bounded Contexts)** con regla de dependencias estricta verificada automáticamente en CI (`test/architecture/architecture_rules_test.dart`):

- `lib/app/`: `AutoCommerceApp`, `AppShell` (5 destinos) y **Composition Root** (`lib/app/di/app_module_providers.dart`), único archivo autorizado a cablear adaptadores concretos de `infrastructure/` contra los puertos de `domain/` mediante **Abstract Factory (`AppModuleFactory`)** según `AppEnvironment`.
- `lib/core/domain/`: primitivas de dominio 100% Dart puro (sin Flutter ni Riverpod):
  - `Money` (**Value Object** en céntimos enteros PEN).
  - `Result<T>` (`Success` / `Failure` — **Result/Either Pattern**).
  - `PlanQuotaPolicy` (**Specification/Policy Pattern** para cuotas Free/Pro).
  - `RoleAuthorizationPolicy` (**RBAC Policy Pattern** Owner vs Operator).
  - `DomainEventBus` (**Observer Pattern** desacoplado entre módulos).
- `lib/core/config/`, `core/theme/`, `core/routing/`, `core/errors/`, `lib/shared/`: configuración pública, tema Material 3 claro/oscuro, `GoRouter` con `refreshListenable`, errores tipados y widgets accesibles.
- `lib/features/<modulo>/` (cada módulo encapsula hasta 4 capas estrictas):
  - `domain/`: entidades inmutables, eventos de dominio, máquinas de estado (`OrderStateMachine`, `PaymentStateMachine`) y **puertos** (`*Repository`, `*Gateway`). **Prohibido importar Flutter, Riverpod, UI o infraestructura.**
  - `application/`: casos de uso (`*UseCase` — **Command / Read Model Facade**) y controladores Riverpod (`*Controller`). Depende únicamente de `domain/` y del Composition Root.
  - `infrastructure/`: adaptadores concretos (`Fake*Repository`, `Fake*Gateway`, y en Fases 2–8 `Supabase*`, `Culqi*`, `WhatsApp*`, `GooglePlay*`). **Nunca importada desde `presentation/` ni `application/`.**
  - `presentation/`: pantallas y widgets puros que consumen `application/` y `domain/`.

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
