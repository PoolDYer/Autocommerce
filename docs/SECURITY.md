# Seguridad y Privacidad — AutoCommerce

## 1. Controles obligatorios de seguridad

1. **Secretos fuera del cliente:** `service_role`, tokens de Meta, llaves privadas de Culqi, credenciales de Google Play Developer API y claves de IA residen únicamente en secretos del backend (Supabase Secrets). Jamás en `app/`, Git o prompts.
2. **Aislamiento multiempresa (RLS + backend):** RLS en todas las tablas con `USING` y `WITH CHECK`, claves foráneas compuestas por `business_id` y verificación explícita de tenant en Edge Functions y RPCs.
3. **Webhooks autenticados e idempotentes:**
   - WhatsApp: verificación GET (`hub.verify_token`) y firma HMAC-SHA256 (`X-Hub-Signature-256`) en POST sobre raw body.
   - Pagos: verificación del proveedor + consulta autoritativa contra la API del PSP antes de cambiar estado.
   - RTDN Google Play: validación OIDC (emisor, audiencia, firma) + consulta a Google Play Developer API.
   - Deduplicación mediante `webhook_events(provider, event_key)`.
4. **Integridad monetaria y de pagos:**
   - Importes en enteros (`*_minor` en céntimos).
   - Totales recalculados en servidor a partir de `order_items` congelados.
   - Prohibido aprobar pagos a partir de capturas de pantalla, mensajes del cliente o resultados no verificados desde Flutter.
   - Conciliación manual diferenciada (`reconciled_manually`) con usuario, fecha y motivo en `audit_logs`.
5. **Defensa contra prompt injection:**
   - Mensajes de clientes y textos de catálogo se tratan como datos no confiables.
   - La IA solo invoca herramientas tipadas cuyo `business_id` es inyectado por el servidor.
   - Prohibido ejecutar SQL libre, alterar precios o aprobar pagos desde el adaptador de IA.
6. **Subida de archivos:** validar MIME real, tamaño máximo y ruta aislada por `business_id` en Supabase Storage.
7. **Logs sanitizados:** registrar `correlation_id`, códigos y métricas; prohibido registrar teléfonos completos, contenido privado de conversaciones, tokens de compra o credenciales.

## 2. Privacidad y cumplimiento (Perú — Ley N.º 29733 y Google Play)

- Definir roles de responsable/encargado de tratamiento entre plataforma y comercios antes del piloto.
- Publicar Política de Privacidad y Términos adaptados al tratamiento real antes de cualquier prueba con usuarios externos.
- Minimizar datos enviados a proveedores de IA; nunca usar datos reales en tiers gratuitos sin garantías contractuales adecuadas.
- Implementar flujo autenticado de eliminación de cuenta (`account-deletion`) y exportación de datos, respetando obligaciones legales de conservación.
- Completar formulario Data Safety y requisitos de eliminación de cuentas de Google Play Console antes de publicar.
