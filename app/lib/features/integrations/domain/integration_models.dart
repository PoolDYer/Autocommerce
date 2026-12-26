import '../../../core/domain/result.dart';

enum IntegrationMode { mock, sandbox, production }

class IntegrationSummary {
  const IntegrationSummary({
    required this.id,
    required this.title,
    required this.statusLabel,
    required this.securityNote,
    required this.mode,
    required this.isConnected,
    this.externalAccountId,
  });

  final String id;
  final String title;
  final String statusLabel;
  final String securityNote;
  final IntegrationMode mode;
  final bool isConnected;
  final String? externalAccountId;
}

/// Puerto de estado y vinculación segura de integraciones (WhatsApp Cloud API, Culqi).
abstract interface class IntegrationsRepository {
  List<IntegrationSummary> loadIntegrations();

  Future<Result<List<IntegrationSummary>>> fetchIntegrations(String businessId);

  Future<Result<IntegrationSummary>> saveChannelConnection({
    required String businessId,
    required String channelType,
    required String externalAccountId,
    required bool connected,
  });
}
