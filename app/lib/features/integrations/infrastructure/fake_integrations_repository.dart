import '../../../core/domain/result.dart';
import '../domain/integration_models.dart';

final class FakeIntegrationsRepository implements IntegrationsRepository {
  const FakeIntegrationsRepository();

  @override
  List<IntegrationSummary> loadIntegrations() => const [
    IntegrationSummary(
      id: 'whatsapp',
      title: 'WhatsApp Business Platform (Cloud API)',
      statusLabel: 'Simulador local DEMO · Listo para WhatsApp Cloud API',
      securityNote:
          'Los tokens de Meta jamás se almacenan en la app Android; '
          'residen exclusivamente en secretos del servidor.',
      mode: IntegrationMode.mock,
      isConnected: true,
    ),
    IntegrationSummary(
      id: 'payments',
      title: 'Proveedor de pagos del comercio (Culqi)',
      statusLabel: 'Simulador local DEMO · Listo para Culqi',
      securityNote:
          'Cada comercio debe ser titular de su propia cuenta habilitada. '
          'La plataforma nunca recauda dinero de terceros en una cuenta propia.',
      mode: IntegrationMode.sandbox,
      isConnected: false,
    ),
  ];

  @override
  Future<Result<List<IntegrationSummary>>> fetchIntegrations(
    String businessId,
  ) async => Success(loadIntegrations());

  @override
  Future<Result<IntegrationSummary>> saveChannelConnection({
    required String businessId,
    required String channelType,
    required String externalAccountId,
    required bool connected,
  }) async {
    return Success(
      IntegrationSummary(
        id: channelType,
        title: channelType == 'whatsapp'
            ? 'WhatsApp Business Platform (Cloud API)'
            : 'Proveedor de pagos del comercio (Culqi)',
        statusLabel: connected ? 'Conectado (DEMO)' : 'Desconectado',
        securityNote:
            'Credenciales privadas almacenadas exclusivamente en el backend.',
        mode: IntegrationMode.mock,
        isConnected: connected,
        externalAccountId: externalAccountId,
      ),
    );
  }
}
