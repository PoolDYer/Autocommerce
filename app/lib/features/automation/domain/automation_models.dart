/// Configuración del motor de automatización por negocio (Sección 9).
class AutomationConfig {
  const AutomationConfig({
    required this.enabled,
    required this.onlyDuringBusinessHours,
    required this.handoffOnPaymentEvidence,
    required this.welcomeMessage,
  });

  final bool enabled;
  final bool onlyDuringBusinessHours;

  /// Invariante de seguridad: siempre `true` (jamás aprobar pagos por capturas).
  final bool handoffOnPaymentEvidence;
  final String welcomeMessage;

  AutomationConfig copyWith({
    bool? enabled,
    bool? onlyDuringBusinessHours,
    String? welcomeMessage,
  }) {
    return AutomationConfig(
      enabled: enabled ?? this.enabled,
      onlyDuringBusinessHours:
          onlyDuringBusinessHours ?? this.onlyDuringBusinessHours,
      handoffOnPaymentEvidence: true,
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
    );
  }
}

/// Puerto de configuración de automatización (Fase 4 / Supabase).
abstract interface class AutomationRepository {
  AutomationConfig loadConfig();
}

/// Puerto de proveedor de IA opcional (Sección 9 — Fake / Gemini dev / Paid prod).
abstract interface class AiAssistantGateway {
  String get providerName;
  bool get isSimulated;
}
