import '../../../core/domain/result.dart';
import '../../../core/errors/app_error.dart';
import '../domain/channel_gateway.dart';
import '../domain/conversation_models.dart';

/// Caso de uso: pausar o reactivar la automatización en una conversación.
final class ToggleConversationAutomationUseCase {
  const ToggleConversationAutomationUseCase();

  Result<ConversationThread> execute({
    required List<ConversationThread> threads,
    required String threadId,
  }) {
    final match = threads.where((t) => t.id == threadId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Conversación no encontrada.'));
    }

    final current = match.first;
    final nextState = current.state == ConversationState.botActive
        ? ConversationState.humanHandoff
        : ConversationState.botActive;

    return Success(current.copyWith(state: nextState));
  }
}

/// Caso de uso: enviar respuesta manual a través del puerto [ChannelGateway]
/// y pausar el bot automáticamente (handoff humano).
final class SendManualReplyUseCase {
  const SendManualReplyUseCase(this._channelGateway);

  final ChannelGateway _channelGateway;

  Result<ConversationThread> execute({
    required List<ConversationThread> threads,
    required String businessId,
    required String threadId,
    required String body,
  }) {
    final match = threads.where((t) => t.id == threadId);
    if (match.isEmpty) {
      return const Failure(NotFoundAppError('Conversación no encontrada.'));
    }

    final trimmed = body.trim();
    final sendResult = _channelGateway.sendReply(
      businessId: businessId,
      threadId: threadId,
      body: trimmed,
    );

    return sendResult.map((messageId) {
      final current = match.first;
      return current.copyWith(
        state: ConversationState.humanHandoff,
        unreadCount: 0,
        lastMessagePreview: trimmed,
        lastActivityLabel: 'Ahora',
        messages: [
          ...current.messages,
          ChatMessage(
            id: messageId,
            direction: MessageDirection.outboundOperator,
            body: trimmed,
            timeLabel: 'Ahora',
          ),
        ],
      );
    });
  }
}
