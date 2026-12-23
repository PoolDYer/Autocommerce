# PRD — AutoCommerce (MVP)

**Versión:** 1.0  
**Mercado inicial:** Ayacucho, Perú (`es-PE`, `PEN`, `America/Lima`)  
**Plataforma inicial:** Android (Google Play Store)

## 1. Problema y objetivo

Pequeños negocios locales (rubro inicial piloto: restaurantes y tiendas con catálogo estable que venden por WhatsApp) pierden tiempo y pedidos al responder consultas repetitivas, copiar pedidos manualmente, calcular totales y conciliar pagos sin un flujo ordenado.

**Objetivo del MVP:** demostrar de extremo a extremo el flujo `consulta → catálogo → borrador/pedido → verificación de pago → entrega`, permitiendo al comerciante supervisar e intervenir desde Android, comenzando con modo DEMO y avanzando únicamente mediante integraciones oficiales.

## 2. Segmento de entrada y validación previa

- **Segmento piloto recomendado:** restaurantes que reciben pedidos por WhatsApp (alta frecuencia de consultas de menú, horarios, delivery/recojo y pagos por billetera/efectivo).
- **Criterios de validación local (10–15 entrevistas en Ayacucho):**
  - ≥ 5 comercios reconocen el mismo problema.
  - ≥ 3 aceptan participar en un piloto.
  - ≥ 2 muestran disposición concreta a pagar tras probarlo.

## 3. Roles de usuario

- **Propietario (Owner):** configura negocio, horarios, FAQ, catálogo, equipo, integraciones, automatización y plan/suscripción.
- **Operador (Operator):** atiende bandeja de conversaciones, gestiona catálogo y pedidos autorizados, pausa/reactiva automatización. Sin acceso a secretos, facturación ni administración de membresías.

## 4. Requisitos P0 y criterios de aceptación por módulo

| Módulo | Requisitos P0 | Criterios de aceptación |
|---|---|---|
| Autenticación y onboarding | Registro, inicio, recuperación, alta de negocio inicial | Usuario crea cuenta y negocio; rutas protegidas; soporte de modo DEMO antes de conectar terceros |
| Dashboard | Consultas, pedidos, ventas confirmadas, pendientes, estado de conexión | Muestra métricas consistentes en PEN y estado real/DEMO de integraciones |
| Catálogo | Categorías, productos, variantes simples, precio en céntimos, disponibilidad | Alta/edición sin decimales flotantes; productos inactivos no se ofrecen como disponibles |
| Configuración de negocio | Horarios, ubicación comercial, delivery/recojo, FAQ | El motor de automatización consulta exclusivamente estos datos verificados |
| Conversaciones | Lista con filtros/búsqueda, historial, respuesta manual, pausa/handoff | Un operador puede tomar control inmediato y pausar el bot en una conversación |
| Automatización | Reglas deterministas + adaptador IA opcional, herramientas validadas | Nunca inventa precios/stock ni confirma pagos por texto o capturas; aplica límites del plan |
| Pedidos | Borrador, confirmación con snapshot de precios, estados permitidos | Totales calculados en servidor; transiciones inválidas rechazadas |
| Cobros | Enlace sandbox (Culqi) o medio manual, conciliación auditada | Pago solo pasa a `verified` por confirmación del proveedor o `reconciled_manually` auditado |
| Integraciones | WhatsApp Cloud API (pruebas) y pasarela sandbox | Separación explícita `mock` / `sandbox` / `prod`; desconexión controlada |
| Planes y billing | Free, Pro mensual, Pro anual (Google Play Billing) | Derechos y cuotas controlados en servidor; precios dinámicos de Play; degradación sin borrar datos |

## 5. Fuera de alcance del MVP

- Automatización no oficial de WhatsApp Web o por servicios de accesibilidad.
- Envíos masivos no autorizados (spam).
- Aprobación automática de pagos leyendo notificaciones bancarias o capturas de pantalla.
- Recaudación de fondos de terceros en cuenta bancaria de la plataforma.
- Facturación electrónica tributaria completa, Messenger/Instagram, web admin e iOS.

## 6. Dependencias externas pendientes de aprobación

- **Meta / WhatsApp Business Platform:** cuenta de desarrollador para número de prueba; posteriormente Tech Provider, verificación de negocio, App Review y Embedded Signup para multiempresa.
- **Culqi (u otro PSP autorizado en Perú):** credenciales sandbox y confirmación formal del modelo multiempresa sin recaudar fondos de terceros.
- **Google Play Console:** confirmación de `applicationId`, configuración de producto `pro_subscription` (`monthly`, `annual`), API Google Play Developer y RTDN/Pub/Sub.
- **Firebase:** proyecto de pruebas para FCM (Fase 7).
