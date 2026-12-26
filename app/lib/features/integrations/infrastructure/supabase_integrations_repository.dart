import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/integration_models.dart';

final class SupabaseIntegrationsRepository implements IntegrationsRepository {
  const SupabaseIntegrationsRepository({this.isProduction = true});

  final bool isProduction;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  List<IntegrationSummary> loadIntegrations() => const [];

  @override
  Future<Result<List<IntegrationSummary>>> fetchIntegrations(
    String businessId,
  ) async {
    if (businessId.isEmpty) return const Success([]);
    try {
      final rows = await _client
          .from('channel_connections')
          .select('channel_type, external_account_id, status')
          .eq('business_id', businessId);

      Map<String, dynamic>? wa;
      for (final row in rows) {
        if (row['channel_type'] == 'whatsapp') {
          wa = row;
        }
      }

      final waConnected = wa?['status'] == 'connected';
      final mode = isProduction
          ? IntegrationMode.production
          : IntegrationMode.sandbox;

      return Success([
        IntegrationSummary(
          id: 'whatsapp',
          title: 'WhatsApp Business Platform (Cloud API)',
          statusLabel: waConnected
              ? 'Conectado · ID ${wa?['external_account_id'] ?? ''}'
              : 'Pendiente de vincular Phone Number ID',
          securityNote:
              'Los tokens de Meta residen únicamente en secretos del servidor; la app solo guarda el identificador público del número.',
          mode: mode,
          isConnected: waConnected,
          externalAccountId: wa?['external_account_id'] as String?,
        ),
        IntegrationSummary(
          id: 'payments',
          title: 'Proveedor de pagos del comercio (Culqi)',
          statusLabel: isProduction
              ? 'Configurado mediante secretos de backend (Producción)'
              : 'Configurado en modo Sandbox en backend',
          securityNote:
              'Las llaves privadas de Culqi nunca se almacenan en el dispositivo; toda validación de cobro ocurre en Edge Functions.',
          mode: mode,
          isConnected: true,
        ),
      ]);
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo consultar el estado de integraciones.'),
      );
    }
  }

  @override
  Future<Result<IntegrationSummary>> saveChannelConnection({
    required String businessId,
    required String channelType,
    required String externalAccountId,
    required bool connected,
  }) async {
    final trimmedId = externalAccountId.trim();
    if (connected && trimmedId.isEmpty) {
      return const Failure(
        ValidationAppError('Ingresa el Phone Number ID oficial de Meta.'),
      );
    }
    try {
      await _client.from('channel_connections').upsert({
        'business_id': businessId,
        'channel_type': channelType,
        'external_account_id': trimmedId.isEmpty ? 'unlinked' : trimmedId,
        'status': connected ? 'connected' : 'disconnected',
      }, onConflict: 'channel_type,external_account_id');

      final refreshed = await fetchIntegrations(businessId);
      return refreshed.fold(
        onSuccess: (items) => Success(
          items.firstWhere(
            (i) => i.id == channelType,
            orElse: () => items.first,
          ),
        ),
        onFailure: Failure.new,
      );
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo guardar la conexión de WhatsApp.'),
      );
    }
  }
}
