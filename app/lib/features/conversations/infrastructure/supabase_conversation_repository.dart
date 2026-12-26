import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/channel_gateway.dart';
import '../domain/conversation_models.dart';

/// Adaptador real de conversaciones y mensajes contra Supabase + WhatsApp Edge Function.
final class SupabaseConversationRepository implements ConversationRepository {
  const SupabaseConversationRepository();

  SupabaseClient get _client => Supabase.instance.client;

  @override
  List<ConversationThread> loadThreads() => const [];

  String _maskPhone(String? raw) {
    if (raw == null || raw.length < 4) return 'WhatsApp';
    final suffix = raw.substring(raw.length - 3);
    return '+•• ••• ••• $suffix';
  }

  @override
  Future<Result<List<ConversationThread>>> fetchThreads(
    String businessId,
  ) async {
    if (businessId.isEmpty) return const Success([]);
    try {
      final rows = await _client
          .from('conversations')
          .select(
            'id, state, last_message_at, window_expires_at, '
            'customers(name, phone), '
            'messages(id, direction, body, created_at)',
          )
          .eq('business_id', businessId)
          .order('last_message_at', ascending: false)
          .limit(60);

      final threads = <ConversationThread>[];
      for (final row in rows) {
        final customer = row['customers'] as Map<String, dynamic>?;
        final rawMessages =
            ((row['messages'] as List<dynamic>?) ?? const [])
                .cast<Map<String, dynamic>>()
              ..sort(
                (a, b) => ((a['created_at'] as String?) ?? '').compareTo(
                  (b['created_at'] as String?) ?? '',
                ),
              );

        final messages = [
          for (final m in rawMessages)
            ChatMessage(
              id: m['id'] as String,
              direction: switch (m['direction'] as String?) {
                'inbound' => MessageDirection.inbound,
                'outbound_bot' => MessageDirection.outboundBot,
                _ => MessageDirection.outboundOperator,
              },
              body: (m['body'] as String?) ?? '',
              timeLabel: _formatTime(m['created_at'] as String?),
            ),
        ];

        threads.add(
          ConversationThread(
            id: row['id'] as String,
            customerName: (customer?['name'] as String?) ?? 'Cliente WhatsApp',
            maskedContact: _maskPhone(customer?['phone'] as String?),
            channelLabel: 'WhatsApp Cloud API',
            state: ConversationState.fromWireValue(
              (row['state'] as String?) ?? 'human_handoff',
            ),
            lastMessagePreview: messages.isNotEmpty
                ? messages.last.body
                : 'Sin mensajes recientes',
            lastActivityLabel: _formatTime(row['last_message_at'] as String?),
            unreadCount: 0,
            messages: messages,
            windowExpiresAtUtc: DateTime.tryParse(
              (row['window_expires_at'] as String?) ?? '',
            )?.toUtc(),
          ),
        );
      }
      return Success(threads);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudieron cargar las conversaciones.'),
      );
    }
  }

  String _formatTime(String? iso) {
    final dt = DateTime.tryParse(iso ?? '')?.toLocal();
    if (dt == null) return '';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Future<Result<void>> updateStateRemote({
    required String businessId,
    required String threadId,
    required ConversationState state,
  }) async {
    try {
      await _client
          .from('conversations')
          .update({'state': state.wireValue})
          .eq('id', threadId)
          .eq('business_id', businessId);
      return const Success(null);
    } on PostgrestException catch (e) {
      return Failure(ValidationAppError(e.message));
    } on Exception {
      return const Failure(
        NetworkAppError('No se pudo actualizar el estado de la conversación.'),
      );
    }
  }

  @override
  Future<Result<void>> sendOperatorMessageRemote({
    required String businessId,
    required String threadId,
    required String body,
  }) async {
    try {
      final resp = await _client.functions.invoke(
        'send-message',
        body: {
          'business_id': businessId,
          'conversation_id': threadId,
          'body': body.trim(),
        },
        headers: {
          'Idempotency-Key':
              'op-$threadId-${DateTime.now().millisecondsSinceEpoch}',
        },
      );
      if (resp.status == 422) {
        return const Failure(
          ValidationAppError(
            'La ventana de servicio de 24 horas de WhatsApp venció. Espera un nuevo mensaje del cliente.',
          ),
        );
      }
      if (resp.status >= 400) {
        return const Failure(
          ValidationAppError('No se pudo enviar el mensaje por WhatsApp.'),
        );
      }
      return const Success(null);
    } on Exception {
      return const Failure(
        NetworkAppError('Error de red al enviar el mensaje.'),
      );
    }
  }
}

final class SupabaseWhatsAppChannelGateway implements ChannelGateway {
  const SupabaseWhatsAppChannelGateway();

  @override
  String get providerName => 'WhatsApp Cloud API';

  @override
  bool get isSimulated => false;

  @override
  Result<String> sendReply({
    required String businessId,
    required String threadId,
    required String body,
  }) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      return const Failure(
        ValidationAppError('Escribe un mensaje antes de enviar.'),
      );
    }
    return Success('wa-queued-${DateTime.now().millisecondsSinceEpoch}');
  }
}
