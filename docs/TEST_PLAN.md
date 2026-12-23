# Plan de Pruebas y Criterios de Calidad — AutoCommerce

## 1. Pirámide de pruebas

| Capa | Herramientas | Casos mínimos obligatorios |
|---|---|---|
| Unitarias Flutter | `flutter test` | Formato monetario en céntimos (`PEN`), validaciones de formularios, reglas de estado, modelos de dominio |
| Widget Flutter | `flutter test` | Navegación 5 destinos, etiqueta `DEMO`, estados vacío/carga/error/offline/límite, flujos de catálogo/pedidos/planes |
| Integración Flutter | `flutter test integration_test` | Flujo E2E con adaptadores `Fake` (consulta → catálogo → pedido → cobro simulado) |
| Unitarias Backend | Deno test (Fases 2+) | Validación de esquemas, firmas HMAC, máquinas de estado, idempotencia, cálculo de totales |
| Base de datos y RLS | `supabase test db` (local) | Usuario A vs Usuario B (lectura/escritura/relación cruzada), Owner vs Operator, suspendidos, anónimos |
| Seguridad / Webhooks | Tests automatizados + checklist | Payloads falsificados, replay/duplicados, prompt injection, montos alterados, token reutilizado |

## 2. Reglas de verificación

- Nunca reportar una prueba como aprobada si no fue ejecutada realmente.
- Las pruebas con adaptadores `Fake` demuestran lógica interna; nunca sustituyen la validación en sandbox real del proveedor externo.
- Antes de cerrar cada fase: ejecutar `dart format`, `flutter analyze`, `flutter test` y (desde Fase 2) pruebas SQL/Edge Functions en local.

## 3. Criterios de salida del MVP

- Cero fugas de datos entre tenants en todas las pruebas RLS y backend.
- Totales y estados de pago siempre calculados/verificados por fuentes autorizadas.
- Idempotencia comprobada ante reintentos de webhooks y comandos.
- Cuotas aplicadas atómicamente incluso bajo concurrencia.
- UI legible y utilizable en pantallas Android económicas con escalado de fuente del sistema.
