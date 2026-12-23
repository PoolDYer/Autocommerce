# Estrategia de Entornos y Despliegue — AutoCommerce

## 1. Entornos

| Entorno | Propósito | Datos | Configuración |
|---|---|---|---|
| `local` | Desarrollo diario, pruebas rápidas y demo offline | Ficticios (`DEMO`) | `--dart-define=APP_ENV=local` |
| `staging` | Integraciones sandbox (WhatsApp test, Culqi sandbox, Play License Testers) | Ficticios / cuentas de prueba | `--dart-define=APP_ENV=staging` + secretos en proyecto Supabase staging |
| `prod` | Piloto autorizado / producción | Datos reales autorizados | Bloqueado hasta Fase 9/10 y aprobación expresa del propietario |

## 2. Reglas estrictas de despliegue

- No desplegar a producción ni activar servicios facturables sin autorización expresa del propietario.
- No ejecutar `supabase db reset` sobre entornos remotos.
- Confirmar marca y `applicationId` definitivo antes de crear la app en Google Play Console.
- Proteger keystore de firma de release y `key.properties` fuera del repositorio; habilitar Play App Signing.
- Verificar API objetivo (targetSdk) y formularios de Google Play (Data Safety, Política de Privacidad, Eliminación de Cuenta) antes de subir el AAB de pruebas internas.

## 3. Generación de artefactos Android

- **Debug (Fase 1+):**
  ```powershell
  cd app
  flutter build apk --debug --dart-define=APP_ENV=local
  ```
- **Release AAB (Fase 9, con firma configurada fuera de Git):**
  ```powershell
  cd app
  flutter analyze
  flutter test
  flutter build appbundle --release --dart-define=APP_ENV=staging
  ```
