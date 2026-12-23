# AutoCommerce (Nombre provisional)

SaaS móvil B2B multiempresa para pequeños negocios (mercado inicial: Ayacucho, Perú) que automatiza la atención comercial por WhatsApp Business Platform, gestión de catálogo, armado de pedidos, cobros verificados y suscripciones mediante Google Play Billing.

> **Estado actual:** Fase 0 (documentación y gobierno técnico) y Fase 1 (proyecto base Flutter Android, sistema de diseño Material 3, Riverpod, GoRouter, navegación de 5 destinos y repositorios `Fake` con datos `DEMO`) completadas. No existen credenciales reales, despliegues a producción ni integraciones activas con proveedores externos.

## Stack tecnológico

- **App móvil:** Flutter + Dart (Android primero), Material 3 personalizado, Riverpod, GoRouter.
- **Backend (Fases 2+):** Supabase (PostgreSQL + RLS multiempresa, Supabase Auth, Storage, Edge Functions en TypeScript/Deno, PostgreSQL Outbox + Cron).
- **Integraciones oficiales planificadas:** WhatsApp Cloud API (sandbox/pruebas primero), proveedor de pagos sandbox (p. ej. Culqi), Google Play Billing + RTDN, Firebase Cloud Messaging.
- **Moneda y zona horaria:** PEN (`S/`, importes en céntimos enteros) · `America/Lima` · Español (`es-PE`).

## Estructura del repositorio

```text
autocommerce/
├── PLAN_MAESTRO_ANTIGRAVITY.md   # Especificación maestra del producto
├── .agents/                      # Reglas permanentes y workflow de verificación
├── docs/                         # Documentación técnica y operativa del MVP
├── app/                          # Aplicación Flutter Android (feature-first)
├── supabase/                     # Estructura para migraciones, seed y Edge Functions
└── .github/workflows/ci.yml      # Integración continua básica (format, analyze, test)
```

## Requisitos locales (Windows)

- Flutter SDK estable (probado con Flutter 3.41.9 / Dart 3.11.5)
- Android Studio + Android SDK (aceptar licencias con `flutter doctor --android-licenses`)
- Git
- Para Fase 2+: Supabase CLI, Docker Desktop (local) y Deno

## Comandos rápidos (Fase 1)

```powershell
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug
```

Para ejecutar en un emulador o dispositivo Android:

```powershell
cd app
flutter run --dart-define=APP_ENV=local
```

## Identificador provisional de aplicación

- Package name provisional Android: `pe.autocommerce.app` (confirmar marca e identificador definitivo antes de vincular Google Play Console).

## Reglas de seguridad y desarrollo

Consulta [`PLAN_MAESTRO_ANTIGRAVITY.md`](PLAN_MAESTRO_ANTIGRAVITY.md), [`.agents/rules/project.md`](.agents/rules/project.md) y [`docs/SECURITY.md`](docs/SECURITY.md). Nunca agregues secretos, `service_role`, ni datos personales reales al repositorio.
