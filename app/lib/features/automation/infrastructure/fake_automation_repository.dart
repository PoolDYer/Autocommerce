import '../domain/automation_models.dart';

final class FakeAutomationRepository implements AutomationRepository {
  const FakeAutomationRepository();

  @override
  AutomationConfig loadConfig() => const AutomationConfig(
    enabled: true,
    onlyDuringBusinessHours: true,
    handoffOnPaymentEvidence: true,
    welcomeMessage:
        '¡Hola! Soy el asistente automático de Sabor Huamanga (DEMO). '
        'Puedo informarte precios reales de nuestra carta, horarios o armar un pedido para tu confirmación.',
  );
}

final class FakeAiAssistantGateway implements AiAssistantGateway {
  const FakeAiAssistantGateway();

  @override
  String get providerName => 'Motor determinista DEMO (sin llamadas IA)';

  @override
  bool get isSimulated => true;
}
