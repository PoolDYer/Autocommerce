import '../domain/integration_models.dart';

final class FakeIntegrationsRepository implements IntegrationsRepository {
  const FakeIntegrationsRepository();

  @override
  List<IntegrationSummary> loadIntegrations() => const [
    IntegrationSummary(
      id: 'whatsapp',
      title: 'WhatsApp Business Platform (Cloud API)',
      statusLabel: 'Fase 1: Simulador local · Fase 5: Número de prueba',
      securityNote:
          'Los tokens de Meta jamás se almacenan en la app Android; '
          'residen exclusivamente en secretos del servidor.',
      mode: IntegrationMode.mock,
      isConnected: true,
    ),
    IntegrationSummary(
      id: 'payments',
      title: 'Proveedor de pagos del comercio (Culqi Sandbox)',
      statusLabel: 'Fase 6: Integración sandbox pendiente',
      securityNote:
          'Cada comercio debe ser titular de su propia cuenta habilitada. '
          'La plataforma nunca recauda dinero de terceros en una cuenta propia.',
      mode: IntegrationMode.sandbox,
      isConnected: false,
    ),
  ];
}
