import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/automation_models.dart';

final class SupabaseAutomationRepository implements AutomationRepository {
  const SupabaseAutomationRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  AutomationConfig loadConfig() => const AutomationConfig(
    enabled: true,
    onlyDuringBusinessHours: true,
    handoffOnPaymentEvidence: true,
    welcomeMessage:
        '¡Hola! Gracias por escribirnos. Te ayudo con nuestro catálogo, horarios y pedidos.',
  );

  @override
  Future<Result<AutomationConfig>> fetchConfig(String businessId) async {
    if (businessId.isEmpty) return Success(loadConfig());
    try {
      final row = await _client
          .from('businesses')
          .select('settings')
          .eq('id', businessId)
          .single();
      final settings = (row['settings'] as Map<String, dynamic>?) ?? {};
      final auto = (settings['automation'] as Map<String, dynamic>?) ?? {};
      return Success(
        AutomationConfig(
          enabled: (auto['enabled'] as bool?) ?? true,
          onlyDuringBusinessHours:
              (auto['only_during_business_hours'] as bool?) ?? true,
          handoffOnPaymentEvidence: true,
          welcomeMessage:
              (auto['welcome_message'] as String?) ??
              loadConfig().welcomeMessage,
        ),
      );
    } on Exception {
      return const Failure(
        NetworkAppError(
          'No se pudo cargar la configuración de automatización.',
        ),
      );
    }
  }

  @override
  Future<Result<AutomationConfig>> saveConfig({
    required String businessId,
    required AutomationConfig config,
  }) async {
    try {
      final row = await _client
          .from('businesses')
          .select('settings')
          .eq('id', businessId)
          .single();
      final current = Map<String, dynamic>.from(
        (row['settings'] as Map<String, dynamic>?) ?? {},
      );
      current['automation'] = {
        'enabled': config.enabled,
        'only_during_business_hours': config.onlyDuringBusinessHours,
        'handoff_on_payment_evidence': true,
        'welcome_message': config.welcomeMessage.trim(),
      };
      await _client
          .from('businesses')
          .update({'settings': current})
          .eq('id', businessId);
      return Success(config);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo guardar la configuración del asistente.'),
      );
    }
  }
}

final class ServerDeterministicAiGateway implements AiAssistantGateway {
  const ServerDeterministicAiGateway();

  @override
  String get providerName => 'Motor determinista oficial (servidor)';

  @override
  bool get isSimulated => false;
}
