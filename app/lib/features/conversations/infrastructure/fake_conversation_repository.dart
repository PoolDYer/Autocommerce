import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/channel_gateway.dart';
import '../domain/conversation_models.dart';

/// Adaptador Fake de conversaciones en memoria (entorno local / pruebas).
final class FakeConversationRepository implements ConversationRepository {
  const FakeConversationRepository();

  @override
  List<ConversationThread> loadThreads() => const [
    ConversationThread(
      id: 'conv-01',
      customerName: 'Lucía Paredes (DEMO)',
      maskedContact: '+51 9•• ••• 214',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.botActive,
      lastMessagePreview: '¿Tienen 2 hamburguesas clásicas para recoger hoy?',
      lastActivityLabel: 'Hace 3 min',
      unreadCount: 1,
      messages: [
        ChatMessage(
          id: 'm1',
          direction: MessageDirection.inbound,
          body: 'Hola, ¿tienen 2 hamburguesas clásicas para recoger hoy?',
          timeLabel: '18:40',
        ),
        ChatMessage(
          id: 'm2',
          direction: MessageDirection.outboundBot,
          body:
              '¡Hola! Soy el asistente automático de Sabor Huamanga (DEMO). '
              'Sí tenemos Hamburguesa Clásica Huamanga a S/ 18.00 c/u (total S/ 36.00). '
              '¿Deseas confirmar tu pedido para recojo en tienda?',
          timeLabel: '18:40',
        ),
      ],
    ),
    ConversationThread(
      id: 'conv-02',
      customerName: 'Jorge Huamán (DEMO)',
      maskedContact: '+51 9•• ••• 881',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.humanHandoff,
      lastMessagePreview: 'Adjunté captura de pago, ¿pueden verificar?',
      lastActivityLabel: 'Hace 14 min',
      unreadCount: 2,
      messages: [
        ChatMessage(
          id: 'm3',
          direction: MessageDirection.inbound,
          body: 'Adjunté captura de pago de mi pedido PED-1041, ¿ya figura?',
          timeLabel: '18:28',
        ),
        ChatMessage(
          id: 'm4',
          direction: MessageDirection.outboundBot,
          body:
              'Gracias por enviar tu comprobante. Por seguridad, un operador '
              'humano verificará el pago antes de confirmar el cobro.',
          timeLabel: '18:28',
        ),
      ],
    ),
    ConversationThread(
      id: 'conv-03',
      customerName: 'Ana Torres (DEMO)',
      maskedContact: '+51 9•• ••• 509',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.closed,
      lastMessagePreview: '¡Muchas gracias, llegó todo perfecto!',
      lastActivityLabel: 'Hoy · 16:10',
      unreadCount: 0,
      messages: [
        ChatMessage(
          id: 'm5',
          direction: MessageDirection.inbound,
          body: '¿Cuál es su horario de atención?',
          timeLabel: '15:52',
        ),
        ChatMessage(
          id: 'm6',
          direction: MessageDirection.outboundBot,
          body:
              'Atendemos de lunes a domingo de 12:00 a 22:00 (hora America/Lima).',
          timeLabel: '15:52',
        ),
        ChatMessage(
          id: 'm7',
          direction: MessageDirection.inbound,
          body: '¡Muchas gracias, llegó todo perfecto!',
          timeLabel: '16:10',
        ),
      ],
    ),
  ];

  @override
  Future<Result<List<ConversationThread>>> fetchThreads(
    String businessId,
  ) async => Success(loadThreads());

  @override
  Future<Result<void>> updateStateRemote({
    required String businessId,
    required String threadId,
    required ConversationState state,
  }) async => const Success(null);

  @override
  Future<Result<void>> sendOperatorMessageRemote({
    required String businessId,
    required String threadId,
    required String body,
  }) async => const Success(null);
}

/// Adaptador simulado de mensajería para entorno local sin envíos reales.
final class FakeWhatsAppChannelGateway implements ChannelGateway {
  const FakeWhatsAppChannelGateway();

  @override
  String get providerName => 'WhatsApp Simulador DEMO';

  @override
  bool get isSimulated => true;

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
    return Success('fake-msg-${threadId}_${trimmed.length}');
  }
}
