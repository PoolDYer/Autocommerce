import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/conversation_models.dart';

class FakeConversationRepository implements ConversationRepository {
  const FakeConversationRepository();

  @override
  List<ConversationThread> loadThreads() => const [
    ConversationThread(
      id: 'conv-01',
      customerName: 'Lucía Paredes (DEMO)',
      maskedContact: '+51 9•• ••• 104',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.botActive,
      lastMessagePreview: 'Sí, confirmo 2 hamburguesas clásicas para recoger.',
      lastActivityLabel: '18:42',
      unreadCount: 1,
      messages: [
        ChatMessage(
          id: 'm-1',
          direction: MessageDirection.inbound,
          body: 'Hola, ¿tienen 2 hamburguesas clásicas para recoger?',
          timeLabel: '18:40',
        ),
        ChatMessage(
          id: 'm-2',
          direction: MessageDirection.outboundBot,
          body:
              '¡Hola! Soy el asistente automático de Sabor Huamanga (DEMO). '
              'Sí tenemos Hamburguesa Clásica Huamanga disponible (S/ 18.00 c/u). '
              'Total calculado por servidor: S/ 36.00 para recojo en tienda. ¿Confirmas el pedido?',
          timeLabel: '18:40',
        ),
        ChatMessage(
          id: 'm-3',
          direction: MessageDirection.inbound,
          body: 'Sí, confirmo 2 hamburguesas clásicas para recoger.',
          timeLabel: '18:42',
        ),
      ],
    ),
    ConversationThread(
      id: 'conv-02',
      customerName: 'Jorge Huamán (DEMO)',
      maskedContact: '+51 9•• ••• 389',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.humanHandoff,
      lastMessagePreview: 'Adjunté captura de pago, ¿ya llegó?',
      lastActivityLabel: '18:15',
      unreadCount: 2,
      messages: [
        ChatMessage(
          id: 'm-4',
          direction: MessageDirection.inbound,
          body: 'Adjunté captura de pago, ¿ya llegó?',
          timeLabel: '18:15',
        ),
        ChatMessage(
          id: 'm-5',
          direction: MessageDirection.outboundBot,
          body:
              'Gracias por enviar la evidencia. El asistente no aprueba pagos por capturas; '
              'derivé tu consulta a un operador para verificación.',
          timeLabel: '18:15',
        ),
      ],
    ),
    ConversationThread(
      id: 'conv-03',
      customerName: 'Ana Torres (DEMO)',
      maskedContact: '+51 9•• ••• 712',
      channelLabel: 'WhatsApp DEMO',
      state: ConversationState.closed,
      lastMessagePreview: '¡Muchas gracias, llegó todo perfecto!',
      lastActivityLabel: 'Ayer',
      unreadCount: 0,
      messages: [
        ChatMessage(
          id: 'm-6',
          direction: MessageDirection.inbound,
          body: '¿Hasta qué hora atienden hoy?',
          timeLabel: 'Ayer',
        ),
        ChatMessage(
          id: 'm-7',
          direction: MessageDirection.outboundBot,
          body:
              'Atendemos de lunes a domingo de 12:00 a 22:00 (hora America/Lima).',
          timeLabel: 'Ayer',
        ),
        ChatMessage(
          id: 'm-8',
          direction: MessageDirection.inbound,
          body: '¡Muchas gracias, llegó todo perfecto!',
          timeLabel: 'Ayer',
        ),
      ],
    ),
  ];
}

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return const FakeConversationRepository();
});

class ConversationsController extends Notifier<List<ConversationThread>> {
  @override
  List<ConversationThread> build() {
    return ref.read(conversationRepositoryProvider).loadThreads();
  }

  void toggleAutomation(String threadId) {
    state = [
      for (final thread in state)
        if (thread.id == threadId)
          thread.copyWith(
            state: thread.state == ConversationState.botActive
                ? ConversationState.humanHandoff
                : ConversationState.botActive,
          )
        else
          thread,
    ];
  }

  void sendManualReply(String threadId, String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      return;
    }

    state = [
      for (final thread in state)
        if (thread.id == threadId)
          thread.copyWith(
            state: ConversationState.humanHandoff,
            unreadCount: 0,
            lastMessagePreview: trimmed,
            lastActivityLabel: 'Ahora',
            messages: [
              ...thread.messages,
              ChatMessage(
                id: 'msg-${thread.messages.length + 1}',
                direction: MessageDirection.outboundOperator,
                body: trimmed,
                timeLabel: 'Ahora',
              ),
            ],
          )
        else
          thread,
    ];
  }
}

final conversationsProvider =
    NotifierProvider<ConversationsController, List<ConversationThread>>(
      ConversationsController.new,
    );
