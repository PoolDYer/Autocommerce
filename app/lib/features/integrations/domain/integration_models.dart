enum IntegrationMode { mock, sandbox, production }

class IntegrationSummary {
  const IntegrationSummary({
    required this.id,
    required this.title,
    required this.statusLabel,
    required this.securityNote,
    required this.mode,
    required this.isConnected,
  });

  final String id;
  final String title;
  final String statusLabel;
  final String securityNote;
  final IntegrationMode mode;
  final bool isConnected;
}

/// Puerto de estado de integraciones (WhatsApp Cloud API, Culqi Sandbox).
abstract interface class IntegrationsRepository {
  List<IntegrationSummary> loadIntegrations();
}
